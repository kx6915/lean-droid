#!/bin/bash
# lean-droid GSI 改包脚本（v0.1）
#
# 输入：AndyYan LineageOS 21 GSI（arm64_bvN，A/B + vanilla + 无 superuser）
# 输出：lean 化后的 system.img + lean-system.img.gz + SHA256SUMS
#
# 能改的（不用重新编译）：
#   - /system/build.prop 追加 lean 属性（见 overlays/system/etc/lean.prop）
#   - /system/etc/hosts 换成 hosts.lean（20 条广告/追踪域名）
#   - 删除清单里的预装应用（见下文 LEAN_REMOVE_APPS，删前先在镜像里核对存在）
#   - 第一次开机后用 device_config 命令把冻结防抖改成 2 秒（见 docs/GSI.md，
#     运行时设置，不写进镜像，因为 DeviceConfig 存在 /data，不存在 system.img）
#
# 不能改的（诚实说明）：
#   - framework Java 补丁（patches/frameworks-base/0001）改不进 GSI，
#     它要重新编译 services.jar。GSI 包里没有这个补丁的效果。
#   - EROFS：GSI 的 system.img 是 ext4，不是 EROFS，改文件系统要重建镜像，
#     本脚本不做。
#   - zRAM：真实 swap 在设备 fstab 里，GSI 改不了。
#   - 内核、vendor、dtbo、vbmeta：GSI 不含这些，用设备自带的。
#
# 用法（在 lean-droid 仓根目录）：
#   ./scripts/gsi-lean.sh <gsi.img.gz> [输出目录]
# 需要 root（loop 挂载），需要 gunzip / e2fsck / mount / losetup。
# 失败即停，不会悄悄跳过某一步。
#
# 注意（2026-12-08 实测）：本 VM 没有 /dev/loop*、没有 loop 模块，
# mount -o loop 会失败；/tmp 是 512M tmpfs，须设 TMPDIR 到 workspace。
# 在这台 VM 上改包请用 scripts/gsi-lean-debugfs.sh（debugfs 法，不用挂载）。

set -euo pipefail

GSI_GZ="${1:-}"
OUT_DIR="${2:-gsi-out}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -z "$GSI_GZ" ]; then
    echo "用法: $0 <gsi.img.gz> [输出目录]" >&2
    exit 1
fi
if [ "$(id -u)" -ne 0 ]; then
    echo "错误：需要 root（loop 挂载），请用 sudo 运行。" >&2
    exit 1
fi
for tool in gunzip file e2fsck mount umount sha256sum; do
    command -v "$tool" >/dev/null 2>&1 || { echo "错误：缺少工具 $tool" >&2; exit 1; }
done

mkdir -p "$OUT_DIR"
WORK="$(mktemp -d)"
MNT="$WORK/mnt"
mkdir -p "$MNT"
cleanup() {
    if mountpoint -q "$MNT" 2>/dev/null; then umount "$MNT" || true; fi
    rm -rf "$WORK"
}
trap cleanup EXIT

echo "[1/7] 解压 GSI（保留原压缩包）..."
cp "$GSI_GZ" "$WORK/base.img.gz"
gunzip -f "$WORK/base.img.gz"
IMG="$WORK/base.img"
ls -lh "$IMG"
file "$IMG"

echo "[2/7] 检查 ext4 文件系统（只读）..."
e2fsck -n "$IMG" || {
    echo "警告：e2fsck 返回非 0（见上文），继续前请人工检查。" >&2
    exit 1
}

echo "[3/7] 挂载 system.img（可写）..."
mount -o loop,rw "$IMG" "$MNT"
echo "挂载成功：$(df -h "$MNT" | tail -1)"

echo "[4/7] 清点预装应用（只列清单，不凭记忆删）..."
# 先列出实际存在的文件，下面 LEAN_REMOVE_APPS 只删这里出现过的。
ls "$MNT/system/app" 2>/dev/null | head -n 50 || true
ls "$MNT/system/priv-app" 2>/dev/null | head -n 50 || true
ls "$MNT/product/app" 2>/dev/null | head -n 50 || true

echo "[5/7] 写入 lean 改动..."
# 5a. build.prop 追加 lean 属性（带标记，可回查）
{
    echo ""
    echo "# --- lean-droid (GSI 改包，见 docs/GSI.md) ---"
    echo "# 注意：framework 冻结补丁不在 GSI 里，见 docs/GSI.md“不能改的”。"
    cat "$REPO_ROOT/overlays/system/etc/lean.prop"
    echo "ro.lean.version=0.1-gsi"
    echo "ro.lean.base=lineage-21.0-20261109-arm64_bvN"
} >> "$MNT/system/build.prop"
# 5b. hosts 换成 lean 版（先备份原文件）
if [ -f "$MNT/system/etc/hosts" ]; then
    cp "$MNT/system/etc/hosts" "$MNT/system/etc/hosts.orig"
fi
cp "$REPO_ROOT/overlays/system/etc/hosts.lean" "$MNT/system/etc/hosts"
# 5c. 预装应用删除：默认不删任何东西。
#     原因：GSI 里的应用清单因版本而异，凭记忆删会删错、甚至删掉系统
#     必需组件。删之前先跑上面 [4/7] 的清点，把确认可删的包名写进
#     LEAN_REMOVE_APPS 再放开下面这段。v0.1 先不删。
# LEAN_REMOVE_APPS=""
# for app in $LEAN_REMOVE_APPS; do
#     rm -rf "$MNT/system/app/$app" "$MNT/system/priv-app/$app" \
#            "$MNT/product/app/$app" "$MNT/product/priv-app/$app"
# done

echo "[6/7] 卸载并复查..."
sync
umount "$MNT"
trap - EXIT
e2fsck -n "$IMG"
ls -lh "$IMG"

echo "[7/7] 打包 lean 版 system.img + 校验..."
LEAN_IMG="$OUT_DIR/lean-system.img"
cp "$IMG" "$LEAN_IMG"
gzip -kf "$LEAN_IMG"
rm -f "$OUT_DIR/SHA256SUMS"
( cd "$OUT_DIR" && sha256sum lean-system.img lean-system.img.gz > SHA256SUMS )
rm -rf "$WORK"
echo "完成："
ls -lh "$OUT_DIR/"
cat "$OUT_DIR/SHA256SUMS"
echo ""
echo "注意：这个包只有 system.img（GSI），没有 boot / vendor / vbmeta / recovery。"
echo "刷机方法见 docs/GSI.md。不要声称它已在真机上验证过——v0.1 没有真机验证。"
