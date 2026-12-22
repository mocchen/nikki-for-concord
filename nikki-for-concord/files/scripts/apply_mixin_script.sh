#!/bin/sh

. "/etc/nikki-for-concord/scripts/include.sh"

umask 077

PROG="$1"
PROFILE="$2"
WORK_DIR="$TEMP_DIR/mixin-script"

if [ ! -x "$PROG" ]; then
	log "Mixin" "The core is not executable."
	exit 1
fi
if [ ! -f "$MIXIN_SCRIPT_PATH" ]; then
	log "Mixin" "Mixin script file not found."
	exit 1
fi

rm -rf "$WORK_DIR"
if ! mkdir -p "$WORK_DIR"; then
	log "Mixin" "Failed to create the mixin script work directory."
	exit 1
fi
if ! cp -f "$PROFILE" "$WORK_DIR/config.yaml" || ! cp -f "$MIXIN_SCRIPT_PATH" "$WORK_DIR/mixin.js"; then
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

if ! mv -f "$WORK_DIR/final.yaml" "$PROFILE"; then
	log "Mixin" "Failed to install the mixin script result."
	rm -rf "$WORK_DIR"
	exit 1
fi

rm -rf "$WORK_DIR"
exit 0
