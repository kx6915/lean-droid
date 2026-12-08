# lean-droid product overlay (v0.1 skeleton)
#
# Included from a device product makefile, e.g.:
#   $(call inherit-product, vendor/lean/product/lean.mk)
# It does NOT define a device by itself; see
# device/lean/generic/lean_generic.mk for the (placeholder) device.
#
# Design source: docs/DESIGN.md, docs/MEMORY-POLICY.md.
# This file only sets product-level variables and properties.
# Board-level variables live in device/lean/generic/BoardConfig.mk;
# the BOARD_* lines here are mirrored there and the two must agree.

# --- No GMS ---------------------------------------------------------------
# LineageOS ships without GMS. Nothing is added here on purpose.
# Do not add MindTheGapps / OpenGApps / any GMS bundle.
# (GMS is proprietary and is not in the LineageOS manifest at all.)

# --- Minimal base apps: 5 only -------------------------------------------
# Dialer, messaging, settings, files, browser. Everything else is
# installed on demand by the user, not pre-installed by the system.
# NOTE: the exact module names depend on the device product file
# that includes this file; the list below is the lean-droid intent,
# not a claim that these five names resolve on every device tree.
PRODUCT_PACKAGES += \
    Dialer \
    Messaging \
    Settings \
    DocumentsUI \
    Browser

# --- Dynamic partitions ----------------------------------------------------
# Required for the read-only system + snapshot-rollback update model.
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# --- Read-only compressed system (EROFS) ----------------------------------
# Authoritative value lives in device/lean/generic/BoardConfig.mk;
# mirrored here so a product-only read shows the intent.
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs

# Target: system image around 2 GB. This is a TARGET, not a measured
# value: no full build has been run on this VM (see docs/BUILD.md),
# so the real size is unverified. If a build exceeds it, the build
# fails loudly instead of silently growing -- that is the point.
# 2 GiB = 2147483648 bytes.
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 2147483648

# --- zRAM ------------------------------------------------------------------
# lean-defined flags. Real swap activation is via the device fstab
# (zram0 entry), which is device-specific and is a TODO in
# device/lean/generic/BoardConfig.mk -- do not mistake these
# properties for the swap itself.
PRODUCT_PROPERTY_OVERRIDES += \
    ro.lean.zram.enabled=true \
    ro.lean.zram.size_mb=2048 \
    ro.zram.enabled=true

# --- lean memory / freeze policy -------------------------------------------
# Mirrors overlays/system/etc/lean.prop. The prop file is the runtime
# source of truth; these overrides make the intent visible at build
# time as well.
PRODUCT_PROPERTY_OVERRIDES += \
    persist.device_config.activity_manager_native_boot.use_freezer=true \
    ro.lean.freeze_debounce_ms=2000 \
    ro.lean.no_ad_id=true \
    ro.lean.push_unified=true

# --- No advertising ID, no ad services -------------------------------------
# AdServices is removed at manifest level (repo/manifests/lean-droid.xml)
# and its package still has to be dropped from build/make's
# base_system.mk (TODO, see patches/README.md). Nothing here
# re-adds it.
