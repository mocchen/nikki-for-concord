#!/bin/sh

# Nikki's uninstaller

# uninstall
if [ -x "/bin/opkg" ]; then
	opkg list-installed luci-i18n-nikki-for-concord-* | cut -d ' ' -f 1 | xargs opkg remove
	opkg remove luci-app-nikki-for-concord
	opkg remove nikki-for-concord
elif [ -x "/usr/bin/apk" ]; then
	apk list --installed --manifest luci-i18n-nikki-for-concord-* | cut -d ' ' -f 1 | xargs apk del
	apk del luci-app-nikki-for-concord
	apk del nikki-for-concord
fi
# remove config
rm -f /etc/config/nikki-for-concord
# remove files
rm -rf /etc/nikki-for-concord
# remove log
rm -rf /var/log/nikki-for-concord
# remove temp
rm -rf /var/run/nikki-for-concord
# remove feed
if [ -x "/bin/opkg" ]; then
	if grep -q nikki-for-concord /etc/opkg/customfeeds.conf; then
		sed -i '/nikki-for-concord/d' /etc/opkg/customfeeds.conf
	fi
	wget -O "nikki-for-concord.pub" "https://nikkinikki.pages.dev/key-build.pub"
	opkg-key remove nikki-for-concord.pub
	rm -f nikki-for-concord.pub
elif [ -x "/usr/bin/apk" ]; then
	if grep -q nikki-for-concord /etc/apk/repositories.d/customfeeds.list; then
		sed -i '/nikki-for-concord/d' /etc/apk/repositories.d/customfeeds.list
	fi
	rm -f /etc/apk/keys/nikki-for-concord.pem
fi
