# This is free software, licensed under the Apache License, Version 2.0 .

include $(TOPDIR)/rules.mk

PKG_VERSION:=1.3.0
PKG_RELEASE:=1

PKG_LICENSE:=Apache-2.0
PKG_LICENSE_FILES:=LICENSE

LUCI_TITLE:=LuCI Airoha SoC Status (NPU, CPU, Frame Engine)
LUCI_MAINTAINER:=luanmuc <luanmuc@users.noreply.github.com>
LUCI_URL:=https://github.com/luanmuc/luci-app-airoha-npu
LUCI_DESCRIPTION:=Status page for Airoha EN7581 and AN7583 SoCs: NPU state and \
	reserved memory, the Frame Engine port counters and PSE queues, the PPE \
	flow offload table, plus CPU frequency, governor, temperature and direct \
	PLL overclock. The Frame Engine section and the overclock control need \
	the busybox devmem applet (CONFIG_BUSYBOX_CONFIG_DEVMEM=y), which is off \
	in a default build; without it the rest of the page still works. The PPE \
	table needs CONFIG_KERNEL_DEBUG_FS.
LUCI_DEPENDS:=+luci-base @TARGET_airoha

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
