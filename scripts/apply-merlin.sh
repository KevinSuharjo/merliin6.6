#!/usr/bin/env bash
# Copy merlin-specific files from this repo into the kernel_device_modules tree.
# Only copies files that actually exist; missing files are reported, not fatal,
# so the pipeline stays usable while the port is being built up incrementally.
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
DEVICE="${DEVICE:-$ROOT/active/lancelot/kernel_device_modules-6.6}"
M="$ROOT/merlin"

if [ ! -d "$DEVICE" ]; then
  echo "device tree not found: $DEVICE (run scripts/setup-sources.sh first)" >&2
  exit 1
fi

copy() { # src dst
  if [ -e "$1" ]; then
    mkdir -p "$(dirname "$2")"
    cp -v "$1" "$2"
  else
    echo "  [skip] missing: ${1#$ROOT/}"
  fi
}

copy "$M/merlin.dts"     "$DEVICE/arch/arm64/boot/dts/mediatek/merlin.dts"
copy "$M/merlin.config"  "$DEVICE/kernel/configs/vendor/merlin.config"

for f in "$M"/panel-xiaomi-merlin-*.c; do
  [ -e "$f" ] && copy "$f" "$DEVICE/drivers/gpu/drm/panel/$(basename "$f")"
done

if [ -d "$M/merlin" ]; then
  mkdir -p "$DEVICE/arch/arm64/boot/dts/mediatek/merlin"
  cp -v "$M"/merlin/* "$DEVICE/arch/arm64/boot/dts/mediatek/merlin/" 2>/dev/null || true
fi

echo "== merlin files applied to $DEVICE"
echo "NOTE: Makefile/Kconfig registration (CONFIG_MATCH_XIAOMI_MERLIN, merlin.dtb,"
echo "      panel driver) still needs a patch step — see merlin/NOTES.md."
