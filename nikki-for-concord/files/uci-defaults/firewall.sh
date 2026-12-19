#!/bin/sh

. "$IPKG_INSTROOT/etc/nikki-for-concord/scripts/include.sh"

uci -q batch <<-EOF > /dev/null
	del firewall.nikki_for_concord
	set firewall.nikki_for_concord=include
	set firewall.nikki_for_concord.type=script
	set firewall.nikki_for_concord.path=$FIREWALL_INCLUDE_SH
	set firewall.nikki_for_concord.fw4_compatible=1
	commit firewall
EOF
