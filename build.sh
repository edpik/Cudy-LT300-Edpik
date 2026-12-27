#!/usr/bin/env bash
set -euo pipefail
base=$PWD
src=45e72ff86ba0cdc9a2a944a89ec370281fe53056
git init -q upstream
cd upstream
git fetch --depth=1 https://github.com/kidala123/openwrt-25-12-cudy-lt300v3-kidala.git "$src"
git checkout -q --detach FETCH_HEAD
test "$(git rev-parse HEAD)" = "$src"
sh start.sh
packages="kmod-wireguard wireguard-tools luci-proto-wireguard rpcd-mod-wireguard kmod-tun luci-i18n-base-ru luci-i18n-firewall-ru luci-i18n-sqm-ru coreutils-timeout"
for p in $packages; do
    sed -i "/^# CONFIG_PACKAGE_$p is not set$/d; /^CONFIG_PACKAGE_$p=/d" .config
    echo "CONFIG_PACKAGE_$p=y" >> .config
done
sed -i '/^# CONFIG_LUCI_LANG_ru is not set$/d' .config
echo CONFIG_LUCI_LANG_ru=y >> .config
make defconfig
grep -qx 'CONFIG_TARGET_ramips_mt76x8_DEVICE_cudy_lt300-v3=y' .config
for p in $packages; do
    grep -Fxq "CONFIG_PACKAGE_$p=y" .config || { echo "Missing config: $p"; exit 1; }
done
sh -n "$base/recovery/lite_watchdog.user"
install -Dm755 "$base/recovery/lite_watchdog.user" files/etc/lite_watchdog.user
cat > files/etc/uci-defaults/zz-edpik-recovery <<'EOF'
#!/bin/sh
mkdir -p /etc/crontabs
touch /etc/crontabs/root
grep -qF '/etc/lite_watchdog.user check' /etc/crontabs/root ||
    echo '* * * * * sleep 30; /etc/lite_watchdog.user check' >> /etc/crontabs/root
exit 0
EOF
chmod 755 files/etc/uci-defaults/zz-edpik-recovery
make download -j4
make -j"$(nproc)" || make -j1 V=s
cd bin/targets/ramips/mt76x8
prefix=openwrt-ramips-mt76x8-cudy_lt300-v3
image=$prefix-squashfs-sysupgrade.bin
test -s "$image"
size=$(stat -c %s "$image")
echo "Image bytes: $size"
test "$size" -lt 16252928
for p in $packages sms-tool luci-app-lite-watchdog luci-app-modemdata luci-app-modemband kmod-usb-net-rndis kmod-usb-serial-option; do
    grep -q "^$p " "$prefix.manifest" || { echo "Missing package: $p"; exit 1; }
done
mkdir -p "$base/output"
cp "$image" "$prefix.manifest" *.buildinfo profiles.json "$base/output/"
cd "$base/output"
echo "$src" > upstream-commit.txt
sha256sum * > SHA256SUMS
sha256sum -c SHA256SUMS
