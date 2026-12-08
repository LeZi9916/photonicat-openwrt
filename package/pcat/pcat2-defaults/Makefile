# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=pcat2-defaults
PKG_RELEASE:=1

include $(INCLUDE_DIR)/package.mk

define Package/pcat2-defaults
  SECTION:=base
  CATEGORY:=Base system
  TITLE:=Photonicat v2 factory setup scripts
  DEPENDS:=@TARGET_rockchip_armv8 +block-mount +jq +python3-psutil +python3-pyserial +sfdisk +usbutils
  PKGARCH:=all
endef

define Build/Compile
endef

define Package/pcat2-defaults/install
	$(CP) ./files/* $(1)/
endef

$(eval $(call BuildPackage,pcat2-defaults))
