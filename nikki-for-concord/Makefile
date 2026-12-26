include $(TOPDIR)/rules.mk

PKG_NAME:=nikki-for-concord
PKG_VERSION:=2026.12.12
PKG_RELEASE:=14

PKG_LICENSE:=GPL3.0+
PKG_MAINTAINER:=Joseph Mory <morytyann@gmail.com>

include $(INCLUDE_DIR)/package.mk

# QuickJS is in the OpenWrt 25.12 package feed. 24.10 has no JS mixin runner.
PKG_QUICKJS_DEPENDS:=$(if $(findstring 25.12,$(CONFIG_VERSION_REPO) $(CONFIG_VERSION_NUMBER) $(VERSION_NUMBER)),+quickjs)

define Package/nikki-for-concord
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Transparent Proxy with Concord on OpenWrt.
  URL:=https://github.com/mocchen/nikki-for-concord
  DEPENDS:=+ca-bundle +curl +yq firewall4 +ip-full +kmod-inet-diag +kmod-nft-socket +kmod-nft-tproxy +kmod-tun +kmod-dummy +libgcc1 +libstdcpp6 $(PKG_QUICKJS_DEPENDS)
endef

define Package/nikki-for-concord/conffiles
/etc/config/nikki-for-concord
/etc/nikki-for-concord/mixin.yaml
/etc/nikki-for-concord/mixin.js
endef

define Package/nikki-for-concord/install
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord/ucode
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord/scripts
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord/nftables
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord/profiles
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord/subscriptions
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord/run
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord/run/providers
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord/run/providers/rule
	$(INSTALL_DIR) $(1)/etc/nikki-for-concord/run/providers/proxy

	$(INSTALL_DATA) $(CURDIR)/files/mixin.yaml $(1)/etc/nikki-for-concord/mixin.yaml
	$(INSTALL_DATA) $(CURDIR)/files/mixin.js $(1)/etc/nikki-for-concord/mixin.js

	$(INSTALL_BIN) $(CURDIR)/files/ucode/include.uc $(1)/etc/nikki-for-concord/ucode/include.uc
	$(INSTALL_BIN) $(CURDIR)/files/ucode/mixin.uc $(1)/etc/nikki-for-concord/ucode/mixin.uc
	$(INSTALL_BIN) $(CURDIR)/files/ucode/hijack.ut $(1)/etc/nikki-for-concord/ucode/hijack.ut

	$(INSTALL_BIN) $(CURDIR)/files/scripts/include.sh $(1)/etc/nikki-for-concord/scripts/include.sh
	$(INSTALL_BIN) $(CURDIR)/files/scripts/firewall_include.sh $(1)/etc/nikki-for-concord/scripts/firewall_include.sh
	$(INSTALL_BIN) $(CURDIR)/files/scripts/debug.sh $(1)/etc/nikki-for-concord/scripts/debug.sh
	$(INSTALL_BIN) $(CURDIR)/files/scripts/update_core.sh $(1)/etc/nikki-for-concord/scripts/update_core.sh
	$(INSTALL_BIN) $(CURDIR)/files/scripts/update_dashboard.sh $(1)/etc/nikki-for-concord/scripts/update_dashboard.sh
	$(INSTALL_BIN) $(CURDIR)/files/scripts/timestamp.sh $(1)/etc/nikki-for-concord/scripts/timestamp.sh
	$(INSTALL_BIN) $(CURDIR)/files/scripts/run_core.sh $(1)/etc/nikki-for-concord/scripts/run_core.sh
	$(INSTALL_BIN) $(CURDIR)/files/scripts/apply_mixin_script.sh $(1)/etc/nikki-for-concord/scripts/apply_mixin_script.sh
	$(INSTALL_DATA) $(CURDIR)/files/scripts/mixin_runner.js $(1)/etc/nikki-for-concord/scripts/mixin_runner.js

	$(INSTALL_BIN) $(CURDIR)/files/nftables/geoip_cn.nft $(1)/etc/nikki-for-concord/nftables/geoip_cn.nft
	$(INSTALL_BIN) $(CURDIR)/files/nftables/geoip6_cn.nft $(1)/etc/nikki-for-concord/nftables/geoip6_cn.nft

	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) $(CURDIR)/files/nikki.conf $(1)/etc/config/nikki-for-concord

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) $(CURDIR)/files/nikki.init $(1)/etc/init.d/nikki-for-concord

	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) $(CURDIR)/files/uci-defaults/firewall.sh $(1)/etc/uci-defaults/99_firewall_nikki_for_concord
	$(INSTALL_BIN) $(CURDIR)/files/uci-defaults/init.sh $(1)/etc/uci-defaults/99_init_nikki_for_concord
	$(INSTALL_BIN) $(CURDIR)/files/uci-defaults/migrate.sh $(1)/etc/uci-defaults/99_migrate_nikki_for_concord

	$(INSTALL_DIR) $(1)/etc/hotplug.d/net
	$(INSTALL_BIN) $(CURDIR)/files/nikki.hotplug.net $(1)/etc/hotplug.d/net/99-nikki-for-concord

	$(INSTALL_DIR) $(1)/lib/upgrade/keep.d
	$(INSTALL_DATA) $(CURDIR)/files/nikki.upgrade $(1)/lib/upgrade/keep.d/nikki-for-concord
endef

define Package/nikki-for-concord/postrm
#!/bin/sh
if [ -z $${IPKG_INSTROOT} ]; then
	uci -q batch <<-EOF > /dev/null
		del firewall.nikki_for_concord
		commit firewall
	EOF
fi
endef

define Build/Compile

endef

$(eval $(call BuildPackage,nikki-for-concord))
