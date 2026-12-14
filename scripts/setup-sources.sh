#!/usr/bin/env bash
# Fetch the three upstream MT6768 6.6 source trees and the pinned Clang r510928
# toolchain, arranged exactly as lc44/integration/scripts/build-lancelot.sh expects.
set -Eeuo pipefail

ACK_REPO="${ACK_REPO:-https://gitlab.com/mt6768-dev/kernel-6.6.git}"
ACK_REF="${ACK_REF:-android15-6.6}"
DEV_REPO="${DEV_REPO:-https://gitlab.com/lancelot6.6/kernel-modules-6.6.git}"
DEV_REF="${DEV_REF:-dev/xiaomi-lancelot}"
CONN_REPO="${CONN_REPO:-https://gitlab.com/lancelot6.6/mt6768-connectivity-6.6.git}"
CONN_REF="${CONN_REF:-dev/lancelot}"

# AOSP prebuilt clang used by the lancelot6.6 bring-up.
CLANG_COMMIT="${CLANG_COMMIT:-7b7b8e950886e7c39206e19ef0a6b14692291c78}"
CLANG_SUBDIR="${CLANG_SUBDIR:-clang-r510928}"

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${SRC:-$ROOT/active/lancelot}"
TOOLS="${TOOLS:-$ROOT/tools}"

mkdir -p "$SRC/vendor/mediatek/kernel_modules" "$TOOLS"

clone() { # url ref dest
  local url="$1" ref="$2" dest="$3"
  if [ -d "$dest/.git" ]; then
    echo "== exists, skip: $dest"
    return
  fi
  echo "== clone $url @ $ref"
  git clone --depth 1 -b "$ref" "$url" "$dest"
}

clone "$ACK_REPO"  "$ACK_REF"  "$SRC/kernel-6.6"
clone "$DEV_REPO"  "$DEV_REF"  "$SRC/kernel_device_modules-6.6"
clone "$CONN_REPO" "$CONN_REF" "$SRC/vendor/mediatek/kernel_modules/connectivity"

if [ ! -x "$TOOLS/$CLANG_SUBDIR/bin/clang" ]; then
  echo "== fetch clang $CLANG_COMMIT/$CLANG_SUBDIR"
  url="https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/${CLANG_COMMIT}/${CLANG_SUBDIR}.tar.gz"
  curl -fSL "$url" -o "$TOOLS/clang.tar.gz"
  mkdir -p "$TOOLS/$CLANG_SUBDIR"
  tar -xzf "$TOOLS/clang.tar.gz" -C "$TOOLS/$CLANG_SUBDIR"
  rm -f "$TOOLS/clang.tar.gz"
fi

echo "== toolchain =="
"$TOOLS/$CLANG_SUBDIR/bin/clang" --version | head -1 || true
echo "== sources ready under $SRC =="
