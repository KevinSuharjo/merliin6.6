#!/usr/bin/env bash
# Merlin 6.6 build pipeline — adapted from
# kernel_device_modules-6.6/lc44/integration/scripts/build-lancelot.sh
# Stages: configure | kernel | device | dtbs | connectivity | install | all
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_ROOT="${SOURCE_ROOT:-$ROOT/active/lancelot}"
OUT_ROOT="${OUT_ROOT:-$ROOT/out/merlin}"
CLANG_DIR="${CLANG_DIR:-$ROOT/tools/clang-r510928}"
JOBS="${JOBS:-$(nproc)}"
STAGE="${1:-configure}"

KERNEL="$SOURCE_ROOT/kernel-6.6"
DEVICE="$SOURCE_ROOT/kernel_device_modules-6.6"
OUT="$OUT_ROOT/kernel-6.6"

# Pick the merlin device fragment if present, else fall back to lancelot.
if [ -f "$DEVICE/kernel/configs/vendor/merlin.config" ]; then
  DEVICE_CONFIG="$DEVICE/kernel/configs/vendor/merlin.config"
else
  DEVICE_CONFIG="$DEVICE/kernel/configs/vendor/lancelot.config"
fi

mkdir -p "$OUT" "$ROOT/logs"

export PATH="$CLANG_DIR/bin:/usr/sbin:$PATH"
export KBUILD_BUILD_USER=merlin-bringup KBUILD_BUILD_HOST=linux
export KBUILD_BUILD_TIMESTAMP="$(git -C "$KERNEL" show -s --format=%cD HEAD)"
export SOURCE_DATE_EPOCH="$(git -C "$KERNEL" show -s --format=%ct HEAD)"
export KBUILD_BUILD_VERSION=1
export KERNEL_SRC="$KERNEL" OUT_DIR="$OUT"
export DEVICE_MODULES_REL_DIR=../kernel_device_modules-6.6
export DEVICE_MODULES_PATH="$DEVICE"
export KCONFIG_EXT_PREFIX="$DEVICE/"

[[ -x "$CLANG_DIR/bin/clang" ]] || { echo "Missing clang at $CLANG_DIR (run scripts/setup-sources.sh)"; exit 1; }
"$CLANG_DIR/bin/clang" --version | head -1

km() {
  make -C "$KERNEL" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 -j"$JOBS" \
    KCONFIG_EXT_PREFIX="$KCONFIG_EXT_PREFIX" \
    DEVICE_MODULES_REL_DIR="$DEVICE_MODULES_REL_DIR" \
    DEVICE_MODULES_PATH="$DEVICE_MODULES_PATH" \
    KCFLAGS=-D__ANDROID_COMMON_KERNEL__ "$@"
}

do_configure() {
  km gki_defconfig
  KCONFIG_CONFIG="$OUT/.config" "$KERNEL/scripts/kconfig/merge_config.sh" -m -O "$OUT" \
    "$OUT/.config" \
    "$DEVICE/arch/arm64/configs/mgk_64_k66_defconfig" \
    "$DEVICE/kernel/configs/mt6768_overlay.config" \
    "$DEVICE/kernel/configs/vendor/xiaomi.config" \
    "$DEVICE_CONFIG" \
    "$DEVICE/kernel/configs/sign.config"
  km olddefconfig
}

do_kernel() { km Image Image.gz Image.lz4 modules; }

do_device() {
  local mgm=../kernel_device_modules-6.6/drivers/gpu/mediatek/gpu_mali/mali_valhall/mali-r56p0/drivers/base/arm
  km M="$mgm" CONFIG_MALI_BASE_MODULES=y CONFIG_MALI_MEMORY_GROUP_MANAGER=y modules
  km KBUILD_EXTRA_SYMBOLS="$OUT_ROOT/kernel_device_modules-6.6/$mgm/Module.symvers" \
    M=../kernel_device_modules-6.6 modules
}

do_dtbs() {
  local targets="mediatek/mt6768.dtb"
  [ -f "$DEVICE/arch/arm64/boot/dts/mediatek/merlin.dts" ] && targets="$targets mediatek/merlin.dtb"
  km dtstree=../kernel_device_modules-6.6/arch/arm64/boot/dts $targets
}

do_connectivity() {
  local symvers="$OUT_ROOT/kernel_device_modules-6.6/Module.symvers"
  local rel
  for rel in common wlan/adaptor/build/connac1x; do
    local module="../vendor/mediatek/kernel_modules/connectivity/$rel"
    km M="$module" MTK_PLATFORM=mt6768 TARGET_BUILD_VARIANT=user KBUILD_EXTRA_SYMBOLS="$symvers" modules
    symvers="$symvers $OUT_ROOT/vendor/mediatek/kernel_modules/connectivity/$rel/Module.symvers"
  done
  km M=../vendor/mediatek/kernel_modules/connectivity/wlan/core/gen4m \
    SEGMENT=SP MODULE_NAME=wlan_drv_gen4m_6768 TARGET_BUILD_VARIANT=user \
    KBUILD_EXTRA_SYMBOLS="$symvers" modules
  for rel in bt/mt66xx/wmt gps/gps_stp fmradio/Build/mt6631_6635; do
    km M="../vendor/mediatek/kernel_modules/connectivity/$rel" BT_PLATFORM=connac1x \
      MTK_PLATFORM=mt6768 TARGET_BUILD_VARIANT=user KBUILD_EXTRA_SYMBOLS="$symvers" modules
  done
}

do_install() {
  local stage="$OUT_ROOT/install"
  km INSTALL_MOD_PATH="$stage" INSTALL_MOD_STRIP=1 modules_install
  km M=../kernel_device_modules-6.6 INSTALL_MOD_PATH="$stage" INSTALL_MOD_DIR=extra INSTALL_MOD_STRIP=1 modules_install
  for rel in common wlan/adaptor/build/connac1x wlan/core/gen4m bt/mt66xx/wmt gps/gps_stp fmradio/Build/mt6631_6635; do
    local options=()
    if [ "$rel" = "wlan/core/gen4m" ]; then
      options+=(SEGMENT=SP MODULE_NAME=wlan_drv_gen4m_6768)
    fi
    km M="../vendor/mediatek/kernel_modules/connectivity/$rel" "${options[@]}" \
      BT_PLATFORM=connac1x MTK_PLATFORM=mt6768 TARGET_BUILD_VARIANT=user INSTALL_MOD_STRIP=1 \
      INSTALL_MOD_PATH="$stage" INSTALL_MOD_DIR=extra modules_install
  done
  local release
  release="$(cat "$OUT/include/config/kernel.release")"
  depmod -b "$stage" -a "$release"
}

echo "== stage: $STAGE | device config: ${DEVICE_CONFIG#$DEVICE/}"
case "$STAGE" in
  configure)    do_configure ;;
  kernel)       do_kernel ;;
  device)       do_device ;;
  dtbs)         do_dtbs ;;
  connectivity) do_connectivity ;;
  install)      do_install ;;
  all)          do_configure; do_kernel; do_device; do_dtbs; do_connectivity; do_install ;;
  *) echo "Usage: build-merlin.sh configure|kernel|device|dtbs|connectivity|install|all"; exit 2 ;;
esac
echo "== stage $STAGE done"
