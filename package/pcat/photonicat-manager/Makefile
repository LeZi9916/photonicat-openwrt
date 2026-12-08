# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=photonicat-manager
PKG_VERSION:=0.2.0
PKG_RELEASE:=1

PKG_SOURCE_VERSION:=8df3e024e76b8c3e3bf1028e2f84349895006555
PKG_SOURCE_URL:=https://codeload.github.com/LeZi9916/photonicat-openwrt-daemon/tar.gz
PKG_SOURCE_URL_FILE:=$(PKG_SOURCE_VERSION)
PKG_SOURCE:=photonicat-openwrt-daemon-$(PKG_SOURCE_VERSION).tar.gz
PKG_HASH:=c6f67ae898d31c1198b32640709de69e9275e2ce5bef83789b5b02425b7fe5ad
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_SOURCE:.tar.gz=)

PKG_LICENSE:=MIT
PKG_LICENSE_FILES:=LICENSE

include $(INCLUDE_DIR)/package.mk

PCAT_PACKAGING_DIR:=$(PKG_BUILD_DIR)/packaging/openwrt
PCAT_LINK_WRAPPER:=$(PKG_BUILD_DIR)/aot-link-wrapper.sh

define Package/photonicat-manager
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=Photonicat v1 power management daemon
  URL:=https://github.com/LeZi9916/photonicat-openwrt-daemon
  DEPENDS:=@TARGET_rockchip_armv8 @USE_MUSL +libgcc +rpcd
  CONFLICTS:=pcat-manager pcat-manager-v1
endef

define Package/photonicat-manager/conffiles
/etc/pcat-manager.conf
/etc/pcat-manager-cpu.conf
endef

define Build/Configure
endef

define Build/Compile
	$(INSTALL_BIN) $(PCAT_PACKAGING_DIR)/aot-link-wrapper.sh $(PCAT_LINK_WRAPPER)
	cd $(PKG_BUILD_DIR) && { \
		export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1; \
		if [ "$(HOST_OS)" != Linux ] || ! dotnet --version >/dev/null; then \
			echo "photonicat-manager requires the .NET 11 SDK (11.0.100 or later 11.0 SDK) on a Linux build host." >&2; \
			exit 1; \
		fi; \
		export PCAT_CROSS_GCC="$(TARGET_CROSS)gcc"; \
		for component in Daemon Rpcd; do \
			project="Photonicat.OpenWrt.$$$$component"; \
			dotnet publish "src/$$$$project/$$$$project.csproj" \
				-c Release -r linux-musl-arm64 --self-contained true \
				-p:PublishAot=true -p:CppCompilerAndLinker="$(PCAT_LINK_WRAPPER)" \
				-p:LinkerFlavor=bfd -p:ObjCopyName="$(TARGET_CROSS)objcopy" \
				-p:CompressSymbols=false --artifacts-path "artifacts/$$$$component" \
				--output "publish/$$$$component" || exit $$$$?; \
		done; \
	}
endef

define Package/photonicat-manager/install
	$(INSTALL_DIR) $(1)/usr/bin $(1)/usr/libexec/rpcd $(1)/etc/init.d
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/publish/Daemon/pcat-manager $(1)/usr/bin/
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/publish/Rpcd/pcat $(1)/usr/libexec/rpcd/
	$(INSTALL_BIN) $(PCAT_PACKAGING_DIR)/pcat-cpu-restore.sh $(1)/usr/libexec/pcat-cpu-restore
	$(INSTALL_BIN) $(PCAT_PACKAGING_DIR)/pcat-manager.init $(1)/etc/init.d/pcat-manager
	$(INSTALL_CONF) $(PCAT_PACKAGING_DIR)/pcat-manager.conf $(1)/etc/
	$(INSTALL_CONF) $(PCAT_PACKAGING_DIR)/pcat-manager-cpu.conf $(1)/etc/
	$(INSTALL_BIN) ./files/pcat-factory-reset.sh $(1)/usr/bin/
endef

$(eval $(call BuildPackage,photonicat-manager))
