#!/bin/bash
# apply-patches.sh -- apply lean-droid patches to a synced tree.
#
# Usage:
#   ./scripts/apply-patches.sh [WORK_DIR]
#   WORK_DIR defaults to $HOME/lean-droid-src (the repo-sync root
#   created by scripts/sync.sh). Run from the lean-droid repo root
#   or anywhere; paths are resolved from this script's location.
#
# Patches are applied in filename order. Any failure stops the
# script immediately (set -e). Do not skip a failed patch and
# continue: a half-patched tree is worse than an unpatched one.
# If a patch fails, read the rejection, fix the patch against the
# actual upstream file, and re-run from a clean sync.
set -euo pipefail

WORK_DIR="${1:-$HOME/lean-droid-src}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LEAN_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PATCH_DIR="$LEAN_ROOT/patches"

if [ ! -d "$WORK_DIR/frameworks/base" ]; then
    echo "ERROR: $WORK_DIR/frameworks/base not found." >&2
    echo "Run scripts/sync.sh first." >&2
    exit 1
fi

# Map: patch file -> directory to apply it in (relative to WORK_DIR).
# Add new entries here as new patch directories are added.
apply_one() {
    local patch_file="$1"
    local target_dir="$2"
    echo "== Applying $(basename "$patch_file") in $target_dir =="
    (cd "$WORK_DIR/$target_dir" && git apply --check "$patch_file")
    (cd "$WORK_DIR/$target_dir" && git apply "$patch_file")
    echo "OK: $(basename "$patch_file")"
}

apply_one "$PATCH_DIR/frameworks-base/0001-lean-freeze-first-memory-policy.patch" "frameworks/base"

echo "All patches applied."
echo "Next: ./scripts/build.sh $WORK_DIR"
