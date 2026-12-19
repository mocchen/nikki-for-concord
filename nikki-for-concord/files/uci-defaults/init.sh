#!/bin/sh

. "$IPKG_INSTROOT/etc/nikki-for-concord/scripts/include.sh"

# check nikki-for-concord.config.init
init=$(uci -q get nikki-for-concord.config.init); [ -z "$init" ] && return

# generate random string for api secret and authentication password
random=$(awk 'BEGIN{srand(); printf "%06d", int(rand() * 1000000)}')

# set nikki-for-concord.mixin.api_secret
uci set nikki-for-concord.mixin.api_secret="$random"

# set nikki-for-concord.@authentication[0].password
uci set nikki-for-concord.@authentication[0].password="$random"

# remove nikki-for-concord.config.init
uci del nikki-for-concord.config.init

# commit
uci commit nikki-for-concord

# exit with 0
exit 0
