#!/bin/sh

# Nikki's installer

# check env
if [[ ! -x "/bin/opkg" && ! -x "/usr/bin/apk" || ! -x "/sbin/fw4" ]]; then
	echo "only supports OpenWrt build with firewall4!"
	exit 1
fi

# include openwrt_release
. /etc/openwrt_release

# get branch/arch
arch="$DISTRIB_ARCH"
branch=
case "$DISTRIB_RELEASE" in
	*"24.10"*)
		branch="openwrt-24.10"
		;;
	*"25.12"*)
		branch="openwrt-25.12"
		;;
	"SNAPSHOT")
		branch="SNAPSHOT"
		;;
	*)
		echo "unsupported release: $DISTRIB_RELEASE"
		exit 1
		;;
esac

# feed url
repository_url="https://nikkinikki.pages.dev"
feed_url="$repository_url/$branch/$arch/nikki-for-concord"

if [ -x "/bin/opkg" ]; then
	# update feeds
	echo "update feeds"
	opkg update
	# get languages
	echo "get languages"
	languages=$(opkg list-installed luci-i18n-base-* | cut -d ' ' -f 1 | cut -d '-' -f 4-)
	# get latest version
	echo "get latest version"
	wget -O nikki-for-concord.version $feed_url/index.json
	# install ipks
	echo "install ipks"
	eval "$(jsonfilter -i nikki-for-concord.version -e "nikki_version=@['packages']['nikki-for-concord']" -e "luci_app_nikki_version=@['packages']['luci-app-nikki-for-concord']")"
	opkg install "$feed_url/nikki-for-concord_${nikki_version}_${arch}.ipk"
	opkg install "$feed_url/luci-app-nikki-for-concord_${luci_app_nikki_version}_all.ipk"
	for lang in $languages; do
		lang_version=$(jsonfilter -i nikki-for-concord.version -e "@['packages']['luci-i18n-nikki-for-concord-${lang}']")
		opkg install "$feed_url/luci-i18n-nikki-for-concord-${lang}_${lang_version}_all.ipk"
	done
	
	rm -f nikki-for-concord.version
elif [ -x "/usr/bin/apk" ]; then
	# update feeds
	echo "update feeds"
	apk update
	# get languages
	echo "get languages"
	languages=$(apk list --installed --manifest luci-i18n-base-* | cut -d ' ' -f 1 | cut -d '-' -f 4-)
	# install apks from remote repository
	echo "install apks from remote repository"
	apk add --allow-untrusted -X $feed_url/packages.adb nikki-for-concord luci-app-nikki-for-concord
	for lang in $languages; do
		apk add --allow-untrusted -X $feed_url/packages.adb "luci-i18n-nikki-for-concord-${lang}"
	done
fi

echo "success" 
