#!/bin/bash
# sync.sh -- sync the LineageOS 21 tree + lean-droid overlay.
#
# Usage (on a build machine, NOT on this VM -- see docs/BUILD.md):
#   ./scripts/sync.sh [WORK_DIR]
#   WORK_DIR defaults to $HOME/lean-droid-src
#
# What it does:
#   1. Checks disk (>= 200G free) and RAM (>= 16G). Warns and exits
#      if the machine is too small -- a full AOSP sync is ~150-200G
#      and a build needs 16G+ RAM. Do not bypass this check by
#      editing the numbers; get a bigger machine instead.
#   2. Installs the `repo` tool if missing.
#   3. repo init -u https://github.com/LineageOS/android.git -b lineage-21.0
#   4. Copies repo/manifests/lean-droid.xml to .repo/local_manifests/
#   5. repo sync
#
# It does NOT compile anything and does NOT apply patches.
# See scripts/apply-patches.sh and scripts/build.sh for those steps.
set -euo pipefail

WORK_DIR="${1:-$HOME/lean-droid-src}"
REPO_URL="https://github.com/LineageOS/android.git"
BRANCH="lineage-21.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LEAN_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "== lean-droid sync =="
echo "work dir: $WORK_DIR"
echo "upstream: $REPO_URL ($BRANCH)"

# --- Machine check: disk + RAM -------------------------------------------
# Values are in KiB from df / free. 200G and 16G are minimums, not
# recommendations; a real build machine wants 300G+ disk and 32G RAM.
AVAIL_KB="$(df -k --output=avail "$HOME" | tail -1 | tr -d ' ')"
MEM_KB="$(grep MemTotal /proc/meminfo | awk '{print $2}')"
echo "disk free: $((AVAIL_KB / 1024 / 1024))G, RAM total: $((MEM_KB / 1024 / 1024))G"
if [ "$AVAIL_KB" -lt 209715200 ]; then
    echo "ERROR: less than 200G free disk. Full AOSP sync needs 150-200G." >&2
    echo "Get a bigger disk or a dedicated build machine. Exiting." >&2
    exit 1
fi
if [ "$MEM_KB" -lt 16777216 ]; then
    echo "ERROR: less than 16G RAM. AOSP builds need 16G+ RAM." >&2
    echo "Get a bigger machine. Exiting." >&2
    exit 1
fi

# --- repo tool --------------------------------------------------------------
if ! command -v repo >/dev/null 2>&1; then
    echo "Installing repo tool to ~/.local/bin ..."
    mkdir -p ~/.local/bin
    curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o ~/.local/bin/repo
    chmod +x ~/.local/bin/repo
    export PATH="$HOME/.local/bin:$PATH"
fi
repo --version

# --- init + local manifest + sync -------------------------------------------
mkdir -p "$WORK_DIR"
cd "$WORK_DIR"

if [ ! -d .repo ]; then
    repo init -u "$REPO_URL" -b "$BRANCH"
fi

mkdir -p .repo/local_manifests
cp "$LEAN_ROOT/repo/manifests/lean-droid.xml" .repo/local_manifests/lean-droid.xml
echo "Installed local manifest: .repo/local_manifests/lean-droid.xml"

repo sync -c --no-clone-bundle --no-tags -j"$(nproc)"

echo "Sync done. Next: ./scripts/apply-patches.sh $WORK_DIR"
echo "Then: ./scripts/build.sh $WORK_DIR"
