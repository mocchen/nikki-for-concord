#!/bin/sh

. "/etc/nikki-for-concord/scripts/include.sh"
. "/lib/functions.sh"

CORE_UPDATE_DIR="$TEMP_DIR/core-update"
RELEASE_API_URL="https://api.github.com/repos/concord-net/concord/releases/latest"

cleanup() {
	rm -rf "$CORE_UPDATE_DIR"
	[ -n "$core_binary" ] && rm -f "$core_binary.updating"
	[ -n "$lib_path" ] && rm -f "$lib_path.updating"
}

prepare_files
trap cleanup EXIT INT TERM
config_load nikki-for-concord

config_get core_binary "config" "core_binary" "/usr/bin/concord"
config_get github_accelerate_url "config" "github_accelerate_url"
if [ -z "$core_binary" ]; then
	core_binary="/usr/bin/concord"
fi
case "$core_binary" in
	/*) ;;
	*)
		log "Core" "core_binary must be an absolute path."
		exit 1
		;;
esac

case "$(uname -m)" in
	aarch64|arm64)
		arch="aarch64"
		;;
	x86_64|amd64)
		arch="x86_64"
		;;
	*)
		log "Core" "Automatic core download is not supported on architecture $(uname -m)."
		exit 1
		;;
esac

rm -rf "$CORE_UPDATE_DIR"
mkdir -p "$CORE_UPDATE_DIR/extracted" || {
	log "Core" "Failed to create the core update work directory."
	exit 1
}

log "Core" "Checking the latest Concord release."
if ! curl -fsSL --connect-timeout 15 --max-time 60 --retry 2 --retry-delay 2 \
	-A "nikki-for-concord" -H "Accept: application/vnd.github+json" \
	-o "$CORE_UPDATE_DIR/release.json" "$RELEASE_API_URL"; then
	log "Core" "Failed to fetch the latest Concord release information."
	exit 1
fi

release_tag=$(yq -r '.tag_name // ""' "$CORE_UPDATE_DIR/release.json" 2>/dev/null)
asset_info=$(asset_match="-$arch-unknown-linux-musl.tar.gz" \
	yq -r '.assets[] | select(.name | contains(strenv(asset_match))) | [.name, .browser_download_url, .digest] | @tsv' \
	"$CORE_UPDATE_DIR/release.json" 2>/dev/null | head -n 1)
asset_name=$(printf '%s\n' "$asset_info" | cut -f 1)
asset_url=$(printf '%s\n' "$asset_info" | cut -f 2)
digest=$(printf '%s\n' "$asset_info" | cut -f 3)
expected=${digest#sha256:}

if [ -z "$release_tag" ] || [ -z "$asset_name" ] || [ -z "$asset_url" ]; then
	log "Core" "No compatible Concord musl release was found for $arch."
	exit 1
fi
if [ -n "$github_accelerate_url" ]; then
	case "$github_accelerate_url" in
		http://*|https://*) ;;
		*)
			log "Core" "github_accelerate_url must be an http(s) URL."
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
	log "Core" "The Concord release did not provide a valid SHA-256 digest."
	exit 1
fi

log "Core" "Downloading Concord $release_tag ($arch musl)."
archive="$CORE_UPDATE_DIR/$asset_name"
if ! curl -fsSL --connect-timeout 15 --max-time 300 --retry 3 --retry-delay 2 \
	-A "nikki-for-concord" -o "$archive" "$asset_url"; then
	log "Core" "Failed to download Concord $release_tag."
	exit 1
fi

actual=$(sha256sum "$archive" | awk '{print $1}')
if [ "$actual" != "$expected" ]; then
	log "Core" "Concord download checksum mismatch."
	exit 1
fi

tar -xzf "$archive" -C "$CORE_UPDATE_DIR/extracted" > "$CORE_UPDATE_DIR/tar.out" 2>&1
tar_status=$?
"$SH_DIR/timestamp.sh" < "$CORE_UPDATE_DIR/tar.out" >> "$CORE_LOG_PATH"
if [ "$tar_status" != 0 ]; then
	log "Core" "Failed to extract the Concord release archive."
	exit 1
fi
if [ ! -f "$CORE_UPDATE_DIR/extracted/concord" ] || [ ! -f "$CORE_UPDATE_DIR/extracted/libconcord_tsnet.so" ]; then
	log "Core" "The Concord release archive is missing required files."
	exit 1
fi

if [ -z "$SKIP_PROFILE_TEST" ] && [ -f "$RUN_PROFILE_PATH" ]; then
	"$CORE_UPDATE_DIR/extracted/concord" -t -c "$RUN_PROFILE_PATH" > "$CORE_UPDATE_DIR/profile-test.out" 2>&1
	test_status=$?
	"$SH_DIR/timestamp.sh" < "$CORE_UPDATE_DIR/profile-test.out" >> "$CORE_LOG_PATH"
	if [ "$test_status" != 0 ]; then
		log "Core" "The new Concord binary failed profile validation; keeping the current core."
		exit 1
	fi
fi

core_dir=$(dirname "$core_binary")
lib_path="$core_dir/libconcord_tsnet.so"
if ! mkdir -p "$core_dir"; then
	log "Core" "Failed to create the core binary directory."
	exit 1
fi
if ! cp -f "$CORE_UPDATE_DIR/extracted/concord" "$core_binary.updating"; then
	log "Core" "Failed to stage the Concord binary."
	exit 1
fi
if ! cp -f "$CORE_UPDATE_DIR/extracted/libconcord_tsnet.so" "$lib_path.updating"; then
	log "Core" "Failed to stage libconcord_tsnet.so."
	exit 1
fi
if ! chmod 0755 "$core_binary.updating"; then
	log "Core" "Failed to make the Concord binary executable."
	exit 1
fi
if ! mv -f "$core_binary.updating" "$core_binary"; then
	log "Core" "Failed to install the Concord binary."
	exit 1
fi
if ! mv -f "$lib_path.updating" "$lib_path"; then
	log "Core" "Failed to install libconcord_tsnet.so."
	exit 1
fi

for file in dist.json LICENSE THIRD_PARTY_NOTICES.md; do
	[ -f "$CORE_UPDATE_DIR/extracted/$file" ] && cp -f "$CORE_UPDATE_DIR/extracted/$file" "$core_dir/$file"
done

log "Core" "Concord $release_tag installed successfully."
exit 0
