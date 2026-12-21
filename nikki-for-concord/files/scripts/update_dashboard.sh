#!/bin/sh

. "/etc/nikki-for-concord/scripts/include.sh"
. "/lib/functions.sh"

DASHBOARD_UPDATE_DIR="$TEMP_DIR/dashboard-update"
DASHBOARD_RELEASE_API_URL="https://api.github.com/repos/mocchen/Concord-control-dashboard/releases/latest"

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
config_get github_accelerate_url "config" "github_accelerate_url"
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
archive="$DASHBOARD_UPDATE_DIR/dashboard.zip"
extract_dir="$DASHBOARD_UPDATE_DIR/extracted"

rm -rf "$DASHBOARD_UPDATE_DIR" "$stage_dir" "$previous_dir"
mkdir -p "$extract_dir" || {
	log "Dashboard" "Failed to create the dashboard update work directory."
	exit 1
}

log "Dashboard" "Checking the latest Concord dashboard release."
if ! curl -fsSL --connect-timeout 15 --max-time 60 --retry 2 --retry-delay 2 \
	-A "nikki-for-concord" -H "Accept: application/vnd.github+json" \
	-o "$DASHBOARD_UPDATE_DIR/release.json" "$DASHBOARD_RELEASE_API_URL"; then
	log "Dashboard" "Failed to fetch the latest Concord dashboard release information."
	exit 1
fi

release_tag=$(yq -r '.tag_name // ""' "$DASHBOARD_UPDATE_DIR/release.json" 2>/dev/null)
asset_info=$(asset_match="concord-control-dashboard-" \
	yq -r '.assets[] | select(.name | contains(strenv(asset_match))) | select(.name | contains(".zip")) | [.name, .browser_download_url, .digest] | @tsv' \
	"$DASHBOARD_UPDATE_DIR/release.json" 2>/dev/null | head -n 1)
asset_name=$(printf '%s\n' "$asset_info" | cut -f 1)
asset_url=$(printf '%s\n' "$asset_info" | cut -f 2)
digest=$(printf '%s\n' "$asset_info" | cut -f 3)
expected=${digest#sha256:}

if [ -z "$release_tag" ] || [ -z "$asset_name" ] || [ -z "$asset_url" ]; then
	log "Dashboard" "No Concord dashboard ZIP release asset was found."
	exit 1
fi
if [ -n "$github_accelerate_url" ]; then
	case "$github_accelerate_url" in
		http://*|https://*) ;;
		*)
			log "Dashboard" "github_accelerate_url must be an http(s) URL."
			exit 1
			;;
	esac
	asset_url="${github_accelerate_url%/}/$asset_url"
fi
case "$expected" in
	*[!0-9a-f]*)
		expected=""
		;;
esac
if [ "${#expected}" -ne 64 ]; then
	log "Dashboard" "The Concord dashboard release did not provide a valid SHA-256 digest."
	exit 1
fi

log "Dashboard" "Downloading Concord dashboard $release_tag."
if ! curl -fsSL --connect-timeout 15 --max-time 120 --retry 3 --retry-delay 2 \
	-A "nikki-for-concord" -o "$archive" "$asset_url"; then
	log "Dashboard" "Failed to download Concord dashboard $release_tag."
	exit 1
fi

actual=$(sha256sum "$archive" | awk '{print $1}')
if [ "$actual" != "$expected" ]; then
	log "Dashboard" "Concord dashboard download checksum mismatch."
	exit 1
fi

if ! unzip -q "$archive" -d "$extract_dir" > /dev/null 2>&1; then
	log "Dashboard" "Failed to extract the Concord dashboard archive."
	exit 1
fi

dashboard_root=""
if [ -f "$extract_dir/index.html" ] && [ -f "$extract_dir/src/main.js" ]; then
	dashboard_root="$extract_dir"
else
	for directory in "$extract_dir"/*; do
		if [ -f "$directory/index.html" ] && [ -f "$directory/src/main.js" ]; then
			dashboard_root="$directory"
			break
		fi
	done
fi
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
