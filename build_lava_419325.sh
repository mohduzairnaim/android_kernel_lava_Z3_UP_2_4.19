#!/usr/bin/env bash
set -euo pipefail

# Build UZAIR Kernel 4.19.325-cip132-st16 for LAVA Z3 UP 2 (mt6765)
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="${OUT_DIR:-$SRC_DIR/../out_419325}"

mkdir -p "$OUT_DIR"

COMMON_FLAGS=(
  ARCH=arm64
  CC=clang
  CLANG_TRIPLE="aarch64-linux-gnu-"
  CROSS_COMPILE="aarch64-linux-gnu-"
  LD=ld.lld
  AR=llvm-ar
  NM=llvm-nm
  OBJCOPY=llvm-objcopy
  OBJDUMP=llvm-objdump
  STRIP=llvm-strip
)

if [ ! -f "$OUT_DIR/.config" ]; then
  make -C "$SRC_DIR" O="$OUT_DIR" "${COMMON_FLAGS[@]}" lava_z3_up_2_defconfig
fi

make -C "$SRC_DIR" O="$OUT_DIR" -j"$(nproc)" "${COMMON_FLAGS[@]}" \
  KCFLAGS="-Wno-unused-but-set-variable -Wno-error" \
  Image.gz modules

echo "Done:"
cat "$OUT_DIR/include/generated/utsrelease.h"
ls -lh "$OUT_DIR/arch/arm64/boot/Image.gz"
