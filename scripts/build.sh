#!/bin/bash
# build.sh -- build lean-droid (PLACEHOLDER lunch target, v0.1).
#
# Usage:
#   ./scripts/build.sh [WORK_DIR]
#   WORK_DIR defaults to $HOME/lean-droid-src.
#
# What it does:
#   source build/envsetup.sh
#   lunch lean_generic-userdebug
#   m -j$(nproc)
#
# HONEST WARNING -- read before running:
#   - `lean_generic` is a PLACEHOLDER device (see
#     device/lean/generic/lean_generic.mk). It has no kernel, no
#     vendor blobs and no fstab. Lunching it on a real build machine
#     today will fail or produce an unbootable image. That is
#     expected at v0.1: the first real device (Pixel or RK3588) is
#     chosen during bring-up, and this script's lunch target is
#     replaced with the real one at that point.
#   - Do NOT run this on the current VM: it has ~138G free disk and
#     ~423M free RAM (measured 2026-12-08). A build needs 16G+ RAM
#     and a full synced tree. Run it on a dedicated build machine
#     (Ubuntu 22.04, 32G RAM, 300G+ free disk recommended).
#   - This script does not check for the AdServices follow-up patch
#     (see patches/README.md TODO). Until that patch lands, the
#     build will fail looking for com.android.adservices.
set -euo pipefail

WORK_DIR="${1:-$HOME/lean-droid-src}"

if [ ! -d "$WORK_DIR/build" ]; then
    echo "ERROR: $WORK_DIR/build not found. Run scripts/sync.sh first." >&2
    exit 1
fi

# Machine check (same minimums as sync.sh).
MEM_KB="$(grep MemTotal /proc/meminfo | awk '{print $2}')"
if [ "$MEM_KB" -lt 16777216 ]; then
    echo "ERROR: less than 16G RAM ($((MEM_KB / 1024 / 1024))G). Refusing to build." >&2
    exit 1
fi

echo "WARNING: lean_generic is a placeholder device (see device/lean/generic/)."
echo "A real device target must replace it before this produces a bootable image."
echo "Continuing in 5 seconds -- Ctrl-C to stop."
sleep 5

cd "$WORK_DIR"
# shellcheck disable=SC1091
source build/envsetup.sh
lunch lean_generic-userdebug
m -j"$(nproc)"

echo "Build finished (if it got this far)."
echo "Output images are under \$OUT (out/target/product/lean_generic/)."
