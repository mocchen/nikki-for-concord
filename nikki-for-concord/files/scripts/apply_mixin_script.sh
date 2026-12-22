#!/bin/sh

. "/etc/nikki-for-concord/scripts/include.sh"
. "/lib/functions.sh"

umask 077

PROG="$1"
PROFILE="$2"
WORK_DIR="$TEMP_DIR/mixin-script"
prepare_files
config_load nikki-for-concord
config_get mixin_script_url "mixin" "mixin_script_url" ""

if [ ! -x "$PROG" ]; then
	log "Mixin" "The core is not executable."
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
if ! cp -f "$PROFILE" "$WORK_DIR/config.yaml"; then
	log "Mixin" "Failed to prepare the mixin script inputs."
	rm -rf "$WORK_DIR"
	exit 1
fi

cat > "$WORK_DIR/recipe.yaml" <<'EOF'
compose:
  source:
    path: config.yaml
  script: mixin.js
EOF

if ! "$PROG" -t -c "$WORK_DIR/recipe.yaml" --document > "$WORK_DIR/result.json" 2> "$WORK_DIR/stderr.out"; then
	"$SH_DIR/timestamp.sh" < "$WORK_DIR/result.json" >> "$CORE_LOG_PATH"
	"$SH_DIR/timestamp.sh" < "$WORK_DIR/stderr.out" >> "$CORE_LOG_PATH"
	log "Mixin" "The mixin script failed. Please check the core log."
	rm -rf "$WORK_DIR"
	exit 1
fi

if ! yq -p json -oy -r '.document' "$WORK_DIR/result.json" > "$WORK_DIR/composed.yaml"; then
	log "Mixin" "Failed to read the mixin script result."
	rm -rf "$WORK_DIR"
	exit 1
fi
if [ ! -s "$WORK_DIR/composed.yaml" ]; then
	log "Mixin" "The mixin script produced an empty configuration."
	rm -rf "$WORK_DIR"
	exit 1
fi

cleaned=0
if "$PROG" -t -c "$WORK_DIR/config.yaml" --document > "$WORK_DIR/baseline-result.json" 2> "$WORK_DIR/baseline.err"; then
	if yq -p json -oy -r '.document' "$WORK_DIR/baseline-result.json" > "$WORK_DIR/baseline.yaml" \
		&& [ -s "$WORK_DIR/baseline.yaml" ] \
		&& yq -M -p yaml -o json "$WORK_DIR/config.yaml" > "$WORK_DIR/source.json" \
		&& yq -M -p yaml -o json "$WORK_DIR/baseline.yaml" > "$WORK_DIR/baseline.json" \
		&& yq -M -p yaml -o json "$WORK_DIR/composed.yaml" > "$WORK_DIR/result.json" \
		&& ucode -S "$UCODE_DIR/mixin_clean.uc" > "$WORK_DIR/clean.json" 2> "$WORK_DIR/clean.err" \
		&& [ -s "$WORK_DIR/clean.json" ] \
		&& yq -M -p json -o yaml "$WORK_DIR/clean.json" > "$WORK_DIR/final.yaml" \
		&& [ -s "$WORK_DIR/final.yaml" ] \
		&& "$PROG" -t -c "$WORK_DIR/final.yaml" > "$WORK_DIR/clean-check.json" 2> "$WORK_DIR/clean-check.err"; then
		cleaned=1
	fi
fi

if [ "$cleaned" != 1 ]; then
	log "Mixin" "Warning: failed to compact the mixin result; using the full composed configuration."
	if ! yq -M eval-all '
		select(fi == 0) as $src |
		select(fi == 1) as $doc |
		$doc
		| .["external-controller"] = $src["external-controller"]
		| .["secret"] = $src["secret"]
		| .["external-ui"] = $src["external-ui"]
	' "$WORK_DIR/config.yaml" "$WORK_DIR/composed.yaml" > "$WORK_DIR/final.yaml"; then
		log "Mixin" "Failed to restore the controller settings after the mixin script."
		rm -rf "$WORK_DIR"
		exit 1
	fi
fi

if ! mv -f "$WORK_DIR/final.yaml" "$PROFILE"; then
	log "Mixin" "Failed to install the mixin script result."
	rm -rf "$WORK_DIR"
	exit 1
fi

rm -rf "$WORK_DIR"
exit 0
