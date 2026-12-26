#!/bin/sh

. "/etc/nikki-for-concord/scripts/include.sh"
. "/lib/functions.sh"

umask 077

PROG="$1"
PROFILE="$2"
WORK_DIR="$TEMP_DIR/mixin-script"
RUNNER="$SH_DIR/mixin_runner.js"
prepare_files
config_load nikki-for-concord
config_get mixin_script_url "mixin" "mixin_script_url" ""

if [ ! -x "$PROG" ]; then
	log "Mixin" "The core is not executable."
	exit 1
fi
if ! command -v qjs > /dev/null 2>&1; then
	log "Mixin" "JS mixin scripts need the quickjs package (OpenWrt 25.12 or newer)."
	exit 1
fi
if [ ! -f "$RUNNER" ]; then
	log "Mixin" "The mixin script runner is missing."
	exit 1
fi

rm -rf "$WORK_DIR"
if ! mkdir -p "$WORK_DIR"; then
	log "Mixin" "Failed to create the mixin script work directory."
	exit 1
fi
if [ -n "$mixin_script_url" ]; then
	if curl -fsSL --connect-timeout 15 --max-time 60 --retry 2 --retry-delay 2 \
		-A "nikki-for-concord" -o "$WORK_DIR/mixin.js" "$mixin_script_url"; then
		cp -f "$WORK_DIR/mixin.js" "$MIXIN_SCRIPT_CACHE_PATH" 2>/dev/null
		chmod 600 "$MIXIN_SCRIPT_CACHE_PATH" 2>/dev/null
	else
		log "Mixin" "Failed to download the remote mixin script."
		if [ -f "$MIXIN_SCRIPT_CACHE_PATH" ]; then
			cp -f "$MIXIN_SCRIPT_CACHE_PATH" "$WORK_DIR/mixin.js"
			log "Mixin" "Using the cached remote mixin script."
		else
			rm -rf "$WORK_DIR"
			exit 1
		fi
	fi
else
	if [ ! -f "$MIXIN_SCRIPT_PATH" ]; then
		log "Mixin" "Mixin script file not found."
		rm -rf "$WORK_DIR"
		exit 1
	fi
	cp -f "$MIXIN_SCRIPT_PATH" "$WORK_DIR/mixin.js"
fi
if ! cp -f "$PROFILE" "$WORK_DIR/config.yaml" \
	|| ! yq -M -p yaml -o json "$WORK_DIR/config.yaml" > "$WORK_DIR/input.json" \
	|| [ ! -s "$WORK_DIR/input.json" ]; then
	log "Mixin" "Failed to prepare the mixin script inputs."
	rm -rf "$WORK_DIR"
	exit 1
fi

if command -v timeout > /dev/null 2>&1; then
	timeout 20 qjs --std --memory-limit 134217728 -m "$RUNNER" \
		"$WORK_DIR/input.json" "$WORK_DIR/mixin.js" "$WORK_DIR/result.json" \
		> "$WORK_DIR/qjs.out" 2> "$WORK_DIR/qjs.err"
else
	qjs --std --memory-limit 134217728 -m "$RUNNER" \
		"$WORK_DIR/input.json" "$WORK_DIR/mixin.js" "$WORK_DIR/result.json" \
		> "$WORK_DIR/qjs.out" 2> "$WORK_DIR/qjs.err"
fi
script_status=$?

if [ -s "$WORK_DIR/qjs.err" ]; then
	"$SH_DIR/timestamp.sh" < "$WORK_DIR/qjs.err" >> "$CORE_LOG_PATH"
fi
if [ -s "$WORK_DIR/qjs.out" ]; then
	"$SH_DIR/timestamp.sh" < "$WORK_DIR/qjs.out" >> "$CORE_LOG_PATH"
fi
if [ "$script_status" != 0 ]; then
	log "Mixin" "The mixin script failed. Please check the core log."
	rm -rf "$WORK_DIR"
	exit 1
fi
if [ ! -f "$WORK_DIR/result.json" ]; then
	log "Mixin" "Mixin script returned no configuration; keeping the current profile."
	rm -rf "$WORK_DIR"
	exit 0
fi
if [ ! -s "$WORK_DIR/result.json" ] \
	|| ! yq -M -p json -o yaml "$WORK_DIR/result.json" > "$WORK_DIR/final.yaml" \
	|| [ ! -s "$WORK_DIR/final.yaml" ]; then
	log "Mixin" "Failed to read the mixin script result."
	rm -rf "$WORK_DIR"
	exit 1
fi

if ! "$PROG" -t -c "$WORK_DIR/final.yaml" > "$WORK_DIR/check.json" 2> "$WORK_DIR/check.err"; then
	"$SH_DIR/timestamp.sh" < "$WORK_DIR/check.json" >> "$CORE_LOG_PATH"
	"$SH_DIR/timestamp.sh" < "$WORK_DIR/check.err" >> "$CORE_LOG_PATH"
	log "Mixin" "The mixin script produced an invalid profile. Please check the core log."
	rm -rf "$WORK_DIR"
	exit 1
fi

if ! mv -f "$WORK_DIR/final.yaml" "$PROFILE"; then
	log "Mixin" "Failed to install the mixin script result."
	rm -rf "$WORK_DIR"
	exit 1
fi

rm -rf "$WORK_DIR"
exit 0
