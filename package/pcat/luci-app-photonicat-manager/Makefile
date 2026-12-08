# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-photonicat-manager
PKG_VERSION:=1.0.0
PKG_RELEASE:=1

PKG_SOURCE_VERSION:=43767f4525ad2a6efdc6cac73fb195b810ef76d82d6dc6f8878ba24ddc7974ff
PKG_SOURCE_URL:=https://codeload.github.com/LeZi9916/luci-photonicat-manager/tar.gz
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_SOURCE:=luci-photonicat-manager-$(PKG_SOURCE_VERSION).tar.gz
PKG_HASH:=76b2acfaea17e59dcabcfb06653d445e92b4c9621e7a8d6ece9aa9ed78408f02
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_SOURCE:.tar.gz=)

PKG_LICENSE:=Apache-2.0
PKG_BUILD_DEPENDS:=luci-base/host

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-photonicat-manager
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=LuCI support for the Photonicat power management daemon
  URL:=https://github.com/LeZi9916/luci-photonicat-manager
  DEPENDS:=+luci-base +luci-mod-status +photonicat-manager
  PKGARCH:=all
endef

define Package/luci-app-photonicat-manager/conffiles
/etc/config/pcat-netled
endef

define Build/Configure
endef

define Build/Compile
	$(STAGING_DIR_HOSTPKG)/bin/po2lmo \
		$(PKG_BUILD_DIR)/po/zh_Hans/photonicat-manager.po \
		$(PKG_BUILD_DIR)/photonicat-manager.zh-cn.lmo
endef

define Package/luci-app-photonicat-manager/install
	$(INSTALL_DIR) $(1)/www $(1)/usr/lib/lua/luci/i18n
	$(CP) $(PKG_BUILD_DIR)/htdocs/. $(1)/www/
	$(CP) $(PKG_BUILD_DIR)/root/. $(1)/
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/photonicat-manager.zh-cn.lmo $(1)/usr/lib/lua/luci/i18n/
endef

define Package/luci-app-photonicat-manager/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || {
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	/etc/init.d/rpcd reload 2>/dev/null
}
exit 0
endef

$(eval $(call BuildPackage,luci-app-photonicat-manager))
