#!/bin/sh

. "/etc/nikki-for-concord/scripts/include.sh"
. "/lib/functions.sh"

DASHBOARD_UPDATE_DIR="$TEMP_DIR/dashboard-update"
DASHBOARD_ARCHIVE_URL="https://github.com/mocchen/Concord-control-dashboard/archive/refs/heads/mochen.tar.gz"

cleanup() {
	rm -rf "$DASHBOARD_UPDATE_DIR"
	[ -n "$stage_dir" ] && rm -rf "$stage_dir"
	[ -n "$previous_dir" ] && rm -rf "$previous_dir"
}

prepare_files
trap cleanup EXIT INT TERM
config_load nikki-for-concord

config_get core_home "config" "core_home" "$RUN_DIR"
config_get ui_path "mixin" "ui_path" "ui"
[ -n "$core_home" ] || core_home="$RUN_DIR"
[ -n "$ui_path" ] || ui_path="ui"
ui_path=${ui_path%/}

case "$core_home" in
	/*) ;;
	*)
		log "Dashboard" "core_home must be an absolute path."
		exit 1
		;;
esac
case "$ui_path" in
	""|.|./|/*|*..*)
		log "Dashboard" "ui_path must be a relative path inside core_home."
		exit 1
		;;
esac

ui_dir="$core_home/$ui_path"
stage_dir="$ui_dir.updating"
previous_dir="$ui_dir.previous"
archive="$DASHBOARD_UPDATE_DIR/dashboard.tar.gz"
extract_dir="$DASHBOARD_UPDATE_DIR/extracted"

rm -rf "$DASHBOARD_UPDATE_DIR" "$stage_dir" "$previous_dir"
mkdir -p "$extract_dir" || {
	log "Dashboard" "Failed to create the dashboard update work directory."
	exit 1
}

log "Dashboard" "Downloading the Concord dashboard."
if ! curl -fsSL --connect-timeout 15 --max-time 120 --retry 3 --retry-delay 2 \
	-A "nikki-for-concord" -o "$archive" "$DASHBOARD_ARCHIVE_URL"; then
	log "Dashboard" "Failed to download the Concord dashboard."
	exit 1
fi

if ! tar -xzf "$archive" -C "$extract_dir" > /dev/null 2>&1; then
	log "Dashboard" "Failed to extract the Concord dashboard archive."
	exit 1
fi

dashboard_root=""
for directory in "$extract_dir"/*; do
	if [ -f "$directory/index.html" ] && [ -f "$directory/src/main.js" ]; then
		dashboard_root="$directory"
		break
	fi
done
if [ -z "$dashboard_root" ]; then
	log "Dashboard" "The dashboard archive does not contain index.html and src/main.js."
	exit 1
fi

if ! mkdir -p "$stage_dir"; then
	log "Dashboard" "Failed to create the dashboard staging directory."
	exit 1
fi
for path in index.html src styles assets; do
	if [ ! -e "$dashboard_root/$path" ]; then
		log "Dashboard" "The dashboard archive is missing $path."
		exit 1
	fi
	if ! cp -a "$dashboard_root/$path" "$stage_dir/"; then
		log "Dashboard" "Failed to stage the dashboard files."
		exit 1
	fi
done

if ! mkdir -p "$(dirname "$ui_dir")"; then
	log "Dashboard" "Failed to create the dashboard parent directory."
	exit 1
fi
if [ -e "$ui_dir" ] || [ -L "$ui_dir" ]; then
	if ! mv "$ui_dir" "$previous_dir"; then
		log "Dashboard" "Failed to move the previous dashboard out of the way."
		exit 1
	fi
fi
if ! mv "$stage_dir" "$ui_dir"; then
	[ -e "$previous_dir" ] && mv "$previous_dir" "$ui_dir"
	log "Dashboard" "Failed to install the dashboard files."
	exit 1
fi
rm -rf "$previous_dir"

log "Dashboard" "Dashboard installed successfully."
exit 0
