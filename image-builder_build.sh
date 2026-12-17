#!/bin/bash
#
set -e

PROFILE="asus_tuf-ax6000"
BASE_PACKAGES="-dnsmasq -odhcpd-ipv6only base-files bash block-mount busybox ca-bundle coremark curl \
-dnsmasq-full dropbear ds-lite e2fsprogs fstools htop iwinfo \
libc libgcc -libustream-openssl logd \
losetup swap-utils \
netifd odhcpd stubby \
odhcp6c openssh-sftp-server ppp ppp-mod-pppoe procd \
procd-seccomp resolveip swconfig uboot-envtools uci uclient-fetch urandom-seed \
urngd wget-ssl -wpad-basic-mbedtls wpad-openssl zram-swap aria2 mkf2fs \
vim-runtime vim-full unbound-control unbound-daemon knot-dig knot-libs tcpdump msmtp \
luci-proto-ipv6 luci-proto-ppp luci-proto-nebula nebula nebula-proto \
luci-theme-bootstrap luci-theme-openwrt luci-theme-openwrt-2020 luci-theme-material \
luci-app-firewall luci-base luci-compat luci-lib-ip luci-lib-jsonc luci-lib-ipkg mtd \
luci-app-adblock luci-app-advanced-reboot luci-app-uhttpd \
luci-app-banip luci-app-vnstat2 luci-app-unbound luci-app-nlbwmon \
luci-mod-dashboard luci-mod-network luci-mod-system luci-mod-status luci-mod-admin-full luci-app-wifischedule"
# luci-theme-argon
KMOD_PACKAGES="kmod-gpio-button-hotplug kmod-ipt-nat kmod-ipt-nat6 kmod-loop \
kmod-ppp kmod-pppoe kmod-tun kmod-usb3 kmod-mt7915e kmod-mt7986-firmware mt7986-wo-firmware kmod-usb-ohci kmod-usb-uhci kmod-fs-ext4"

# Add KMOD packages if KMOD_INCLUDED flag is set
TO_INSTALL="$BASE_PACKAGES $KMOD_PACKAGES"

# Work around OpenWrt 25.12.0-25.12.6 ImageBuilder Makefile bug where
# GetABISuffix leaks extra apk tags (e.g. openwrt:section) into package names
# (fixed upstream in openwrt/openwrt commit 2781973f34246c3ec4a06977e5f974c200c397b4).
if [ -f Makefile ] && grep -Fq "grep openwrt:abiversion | awk -F= '{print \$\$2; exit}'" Makefile; then
  python3 - <<'EOF'
from pathlib import Path

makefile = Path("Makefile")
old = "$(shell $(APK) query --fields tags --match provides $(1) | grep openwrt:abiversion | awk -F= '{print $$2; exit}')"
new = "$(shell $(APK) query --fields tags --match provides $(1) | tr ' ' '\\n' | grep '^openwrt:abiversion=' | head -n1 | cut -d= -f2)"
content = makefile.read_text()
assert old in content, "Expected GetABISuffix line not found in Makefile"
makefile.write_text(content.replace(old, new, 1))
EOF
fi

make -j$(nproc) manifest PACKAGES="$TO_INSTALL" PROFILE=$PROFILE
make -j$(nproc) image PACKAGES="$TO_INSTALL" PROFILE=$PROFILE

