# lean_generic.mk -- PLACEHOLDER device product (v0.1 skeleton)
#
# This is NOT a working device tree. It is a placeholder that shows
# the shape of the first real device product and names exactly what
# has to be replaced. Do not try to `lunch` this on a real phone:
# it has no kernel, no vendor blobs, no fstab, no device-specific
# HALs, and it will not boot anything.
#
# First real target (undecided, see docs/BUILD.md and README.md):
#   Pixel (LineageOS device tree already exists) OR RK3588 board.
# The choice is made in v0.1 bring-up, not here. Until then this
# file exists so scripts and docs have a stable lunch name to
# refer to: `lean_generic-userdebug`.
#
# What a real device product must provide (replace every TODO):
#   - TARGET_BOARD_PLATFORM / TARGET_BOOTLOADER_BOARD_NAME
#   - kernel: TARGET_KERNEL_CONFIG, kernel source / prebuilt
#   - vendor blobs / HALs for display, touch, Wi-Fi, audio, camera
#   - fstab with system (erofs, read-only), vendor, userdata, zram0
#   - BOARD_* values in BoardConfig.mk in this same directory
#
# No driver names, SoC codenames, kernel configs or blob paths are
# written here, because none have been verified for any board yet.
# Inventing them would be worse than leaving a TODO.

$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_base.mk)

# lean-droid product overlay: no GMS, minimal apps, erofs, zRAM flags.
$(call inherit-product, vendor/lean/product/lean.mk)

PRODUCT_NAME := lean_generic
PRODUCT_DEVICE := lean_generic
PRODUCT_BRAND := lean-droid
PRODUCT_MODEL := lean-droid generic placeholder
PRODUCT_MANUFACTURER := lean-droid

# TODO(v0.1 bring-up): replace this whole file with the real device
# product (Pixel or RK3588) and delete the word "placeholder" above.
