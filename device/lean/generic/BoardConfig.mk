# BoardConfig.mk -- PLACEHOLDER (v0.1 skeleton)
#
# Same warning as lean_generic.mk in this directory: this is not a
# working board config. Values below are lean-droid TARGETS, not
# measured values from any board. No full build has been run on this
# VM (see docs/BUILD.md), so none of these numbers is verified.
#
# TODO(v0.1 bring-up, Pixel or RK3588): replace every TODO below
# with the real board's values. Do not invent SoC / kernel / blob
# values to fill the gaps.

# --- Architecture: placeholder only ---------------------------------------
# TODO: set TARGET_ARCH / TARGET_CPU_ABI from the real board
# (e.g. arm64 / arm64-v8a). Left unset on purpose here.
TARGET_ARCH := arm64
TARGET_CPU_ABI := arm64-v8a

# --- Read-only compressed system (EROFS) ----------------------------------
# Must agree with overlays/product/lean.mk.
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs

# Target: system image around 2 GB. 2 GiB = 2147483648 bytes.
# Unverified target, not a measured size. The build must fail loudly
# if it is exceeded, not silently grow.
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 2147483648

# --- Dynamic partitions ----------------------------------------------------
BOARD_BUILD_SYSTEM_ROOT_IMAGE := false
BOARD_USES_SYSTEM_OTHER_ODEX := true

# --- zRAM ------------------------------------------------------------------
# TODO: real zram0 entry belongs in the device fstab, not here.
# The lean.mk / lean.prop flags (ro.lean.zram.enabled=true) are only
# policy flags. Do not claim zRAM works until the fstab entry and a
# boot test exist.

# --- Kernel / bootloader / vendor blobs: ALL TODO --------------------------
# TARGET_KERNEL_CONFIG, BOARD_KERNEL_CMDLINE, vendor blobs, HALs,
# display / touch / Wi-Fi bring-up: none of these is filled in here.
# They come from the real device tree (Pixel via LineageOS, or the
# RK3588 vendor tree) during bring-up.
