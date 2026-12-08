#!/bin/bash
# flash-all.sh -- lean-droid one-click fastboot flash (Linux / macOS).
#
# !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
# WARNING -- READ THIS BEFORE RUNNING:
#   - This script ERASES ALL USER DATA (fastboot -w at the end).
#     Back up everything first. Unlocking the bootloader already
#     erases data; this script erases it again on first install.
#   - Only run this on the device named in LEAN_DEVICE below.
#     Flashing the wrong device's images can BRICK the phone.
#   - Only run this from inside an extracted lean-droid fastboot
#     package (the directory that contains boot.img, dtbo.img,
#     vbmeta.img, vendor_boot.img, recovery.img, system.img and
#     SHA256SUMS). Do NOT run it from another directory.
#   - This is a TEMPLATE for Pixel devices, NOT verified on a real
#     phone (v0.1, 2026-12-08). Partition names are the Pixel-generic
#     set verified from LineageOS install guides. Per-device
#     adaptation is REQUIRED: set LEAN_DEVICE, and delete / adjust
#     the vendor_kernel_boot step if your device has no such
#     partition. See docs/FLASHING.md.
# !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
#
# Usage:
#   cd lean-droid-<version>-<codename>-fastboot
#   sha256sum -c SHA256SUMS        # verify first, by hand
#   adb -d reboot bootloader       # phone into fastboot
#   ./flash-all.sh                 # or: LEAN_DEVICE=panther ./flash-all.sh
#
# What it does, in order:
#   1. checks `fastboot` exists
#   2. checks `fastboot devices` sees a phone
#   3. reads `fastboot getvar product` and compares it with
#      LEAN_DEVICE; mismatch -> exit, no flashing
#   4. verifies every .img against SHA256SUMS; mismatch -> exit
#   5. flashes dtbo, vbmeta, boot, vendor_boot,
#      vendor_kernel_boot (only if the file exists in the package),
#      recovery, system -- in that order
#   6. fastboot -w (wipe userdata) -- first install only
#   7. fastboot reboot
#
# Any step that fails stops the script immediately (set -e) and
# prints which step failed. Do NOT re-run the script blindly after
# a failure; read the error first (docs/FLASHING.md section 6).
set -euo pipefail

# ------------------------------------------------------------------
# Per-device configuration -- CHANGE THIS for your device.
# ------------------------------------------------------------------
# Device codename this package is for. Default is the template
# value for Pixel 7 (panther). Flashing any other device with this
# value unchanged is refused by the check in step 3 below.
# Valid examples (Pixel only, from LineageOS guides):
#   panther = Pixel 7, cheetah = Pixel 7 Pro, lynx = Pixel 7a
#   oriole = Pixel 6, raven = Pixel 6 Pro, bluejay = Pixel 6a
#   redfin = Pixel 5, barbet = Pixel 5a
LEAN_DEVICE="${LEAN_DEVICE:-panther}"

# Set to 0 to skip the wipe (upgrade path -- but do NOT use this
# script for upgrades; use recovery sideload instead, see
# docs/FLASHING.md section 4). First install must wipe.
LEAN_WIPE="${LEAN_WIPE:-1}"

# Package directory: the directory this script lives in.
PKG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PKG_DIR"

# Required images in a Pixel-generic fastboot package.
# vendor_kernel_boot.img is OPTIONAL: only Pixel 7 series and
# similar devices have that partition. If the file is absent from
# the package, that step is skipped with a warning (see step 5).
REQUIRED_IMGS="dtbo.img vbmeta.img boot.img vendor_boot.img recovery.img system.img"
OPTIONAL_IMGS="vendor_kernel_boot.img"

step() { echo "==> $*"; }

fail() { echo "ERROR: $*" >&2; exit 1; }

echo "lean-droid flash-all.sh"
echo "  device: $LEAN_DEVICE"
echo "  package dir: $PKG_DIR"
echo "  wipe: $LEAN_WIPE (1 = fastboot -w, first install)"
echo ""
echo "WARNING: this will ERASE ALL USER DATA on the phone."
echo "Press Ctrl-C now to stop. Continuing in 5 seconds..."
sleep 5

# 1. fastboot exists?
step "checking fastboot"
command -v fastboot >/dev/null 2>&1 || fail "fastboot not found. Install Google SDK Platform-Tools first."

# 2. phone connected in fastboot mode?
step "checking fastboot devices"
if ! fastboot devices | grep -q "fastboot"; then
    fail "no device in fastboot mode. Run 'adb -d reboot bootloader' first, then check 'fastboot devices'."
fi
fastboot devices

# 3. codename check -- the most important safety check.
step "checking device codename (expecting $LEAN_DEVICE)"
# fastboot getvar prints e.g. "product: panther" on stdout/stderr
# depending on the fastboot version, so capture both.
PRODUCT="$(fastboot getvar product 2>&1 | grep -i "^product:" | head -n 1 | awk '{print $2}')"
if [ -z "$PRODUCT" ]; then
    fail "could not read device codename (fastboot getvar product returned nothing)."
fi
echo "  device reports product: $PRODUCT"
if [ "$PRODUCT" != "$LEAN_DEVICE" ]; then
    fail "codename mismatch: package is for '$LEAN_DEVICE' but phone reports '$PRODUCT'. Refusing to flash (cross-flashing bricks phones). Download the package for '$PRODUCT' instead."
fi

# 4. files present?
step "checking package files"
for img in $REQUIRED_IMGS; do
    [ -f "$img" ] || fail "missing required image: $img (in $PKG_DIR)"
done
for img in $OPTIONAL_IMGS; do
    if [ -f "$img" ]; then
        echo "  optional image present: $img"
    else
        echo "  optional image absent, will skip: $img"
    fi
done
[ -f SHA256SUMS ] || fail "missing SHA256SUMS. Do not flash a package without checksums."

# 5. SHA256 verification -- every image must match.
step "verifying SHA256SUMS"
# sha256sum -c prints "<file>: OK" per file and exits non-zero on any mismatch.
sha256sum -c SHA256SUMS || fail "SHA256 verification FAILED. Do not flash. Delete and re-download the package."

# 6. flash, in order. Do not reorder these steps.
#    Partition notes (Pixel-generic, template):
#      dtbo         -- device tree overlay, Pixel-generic
#      vbmeta       -- Verified Boot metadata, Pixel-generic
#      boot         -- kernel + ramdisk, Pixel-generic
#      vendor_boot  -- vendor ramdisk, Pixel-generic
#      vendor_kernel_boot -- kernel boot image, Pixel 7 series only.
#        Skip if your device has no such partition; flashing a
#        non-existent partition fails the whole script, which is
#        why this step is conditional on the file existing.
#      recovery     -- lean-droid recovery, Pixel-generic
#      system       -- system image, Pixel-generic
#    RK3588 boards and other non-Pixel devices have DIFFERENT
#    partition names. Do NOT run this script on them unchanged.
step "flashing dtbo"
fastboot flash dtbo dtbo.img
step "flashing vbmeta"
fastboot flash vbmeta vbmeta.img
step "flashing boot"
fastboot flash boot boot.img
step "flashing vendor_boot"
fastboot flash vendor_boot vendor_boot.img
if [ -f vendor_kernel_boot.img ]; then
    step "flashing vendor_kernel_boot"
    fastboot flash vendor_kernel_boot vendor_kernel_boot.img
else
    echo "  skipping vendor_kernel_boot (no such image in this package)"
fi
step "flashing recovery"
fastboot flash recovery recovery.img
step "flashing system"
fastboot flash system system.img

# 7. wipe (first install only).
if [ "$LEAN_WIPE" = "1" ]; then
    step "wiping userdata (fastboot -w)"
    fastboot -w
else
    echo "  skipping wipe (LEAN_WIPE=0). Only do this if you know why."
fi

# 8. reboot.
step "rebooting"
fastboot reboot

echo ""
echo "Done. First boot is slow -- wait patiently, do not unplug."
echo "Then check docs/FLASHING.md section 3.3 (version, Wi-Fi, calls, camera)."
