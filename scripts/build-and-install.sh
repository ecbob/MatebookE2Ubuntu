#!/bin/bash
# 在构建机（性能更强）上编译 DRR-WXX 补丁 i915 模块，再传到目标平板安装。
#
# 用法（构建机）:
#   ./build-and-install.sh <target-host> <target-user> <kernel-release> [patches-dir]
# 例:
#   ./build-and-install.sh 192.168.1.3 ecbob-metabooke 7.3.0-23-generic ./patches
#
# 前置: 构建机已装 build-essential flex bison libssl-dev libelf-dev libdw-dev pahole
#       且 apt install linux-source-7.3.0 完成（取 /usr/src/linux-source-7.3.0/*.tar.bz2）
# 目标机: sudo 密码经 stdin 管道送达（见脚本内 SUDO_PW 提示），或改用免密 sudo。
set -euo pipefail

TARGET_HOST=${1:?用法: $0 <target-host> <target-user> <kernel-release> [patches-dir]}
TARGET_USER=${2:?}
KERNEL_RELEASE=${3:?}
PATCHES_DIR=${4:-./patches}
BUILD_DIR=${BUILD_DIR:-/tmp/linux-build}
SRC=$BUILD_DIR/src

echo "== 1. 从目标机拉 .config 与 Module.symvers =="
mkdir -p "$BUILD_DIR"
scp -i ~/.ssh/id_ed25519 "$TARGET_USER@$TARGET_HOST:/usr/src/linux-headers-$KERNEL_RELEASE/Module.symvers" \
    "$BUILD_DIR/Module.symvers"
# /boot/config 属 root：先在目标机 sudo 拷一份 644 再 scp
printf '%s\n' "${SUDO_PW:?请先设置 SUDO_PW 环境变量（目标机 sudo 密码）}" | \
    ssh -i ~/.ssh/id_ed25519 "$TARGET_USER@$TARGET_HOST" \
    "sudo -S -p '' bash -c 'cp /boot/config-$KERNEL_RELEASE /tmp/kconfig && chmod 644 /tmp/kconfig'"
scp -i ~/.ssh/id_ed25519 "$TARGET_USER@$TARGET_HOST:/tmp/kconfig" "$BUILD_DIR/.config"

echo "== 2. 解压内核源码（支持符号链接的文件系统，如 tmpfs）=="
rm -rf "$SRC"; mkdir -p "$SRC"
tar -xjf /usr/src/linux-source-7.3.0/linux-source-7.3.0.tar.bz2 -C "$SRC" --strip-components=1
cp "$BUILD_DIR/.config" "$SRC/.config"
cp "$BUILD_DIR/Module.symvers" "$SRC/Module.symvers"

echo "== 3. 按序打补丁 =="
cd "$SRC"
for p in "$PATCHES_DIR"/0*.patch; do
    echo "-- $p"
    patch -p1 < "$p"
done

echo "== 4. 编译 =="
make -j"$(nproc)" olddefconfig
grep -q '^CONFIG_DEBUG_INFO_BTF_MODULES=y' .config || { echo "ERROR: BTF 未开启（缺 pahole？）"; exit 1; }
make -j"$(nproc)" modules_prepare
make -j"$(nproc)" M=drivers/gpu/drm/i915 modules
# 修正 vermagic 为目标内核 release
sed -i "s/#define UTS_RELEASE \".*\"/#define UTS_RELEASE \"$KERNEL_RELEASE\"/" include/generated/utsrelease.h
make -j"$(nproc)" M=drivers/gpu/drm/i915 modules
strings -a drivers/gpu/drm/i915/i915.ko | grep -m1 '^vermagic='

echo "== 5. 传目标机安装 override =="
scp -i ~/.ssh/id_ed25519 drivers/gpu/drm/i915/i915.ko "$TARGET_USER@$TARGET_HOST:/tmp/i915.ko"
printf '%s\n' "$SUDO_PW" | ssh -i ~/.ssh/id_ed25519 "$TARGET_USER@$TARGET_HOST" \
    "sudo -S -p '' bash -c 'install -d -m 0755 /lib/modules/$KERNEL_RELEASE/updates/dkms && install -m 0644 /tmp/i915.ko /lib/modules/$KERNEL_RELEASE/updates/dkms/i915.ko && depmod -a $KERNEL_RELEASE && update-initramfs -u -k $KERNEL_RELEASE'"
echo "安装完成，请重启目标机验证。GRUB 保持 quiet splash；需黑名单 xe:"
echo "  printf 'blacklist xe\nalias xe off\n' | sudo tee /etc/modprobe.d/blacklist-xe.conf && sudo update-initramfs -u -k $KERNEL_RELEASE"
