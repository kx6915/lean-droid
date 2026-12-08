#!/bin/bash
# lean-droid GSI 改包脚本（debugfs 版，v0.1）
#
# 为什么要有这个版本：scripts/gsi-lean.sh 用 loop 挂载，但本 VM
# 没有 /dev/loop*、没有 loop 模块，mount -o loop 会报
# "mount failed: No such file or directory"。实测 2026-12-08，
# /tmp 还是 512M tmpfs，mktemp 也会爆盘，要设 TMPDIR 到 workspace。
# 本脚本不用挂载，改用 debugfs 的 rm + write 直接改 ext4 镜像，
# 在这台 VM 上实测走通。
#
# 输入：已解压的 GSI system.img（raw ext4，约 2.5GB）
# 输出：lean 化后的 lean-system.img + lean-system.img.gz + SHA256SUMS
#
# 改动与 gsi-lean.sh 相同：
#   - /system/build.prop 追加 lean 属性（overlays/system/etc/lean.prop
#     + ro.lean.version=0.1-gsi + ro.lean.base=...）
#   - /system/etc/hosts 换成 hosts.lean（20 条），原文件备份为 hosts.orig
#   - 预装应用 v0.1 不删（原因见 docs/GSI.md）
#
# 不能改的（同 gsi-lean.sh）：framework Java 补丁、EROFS、zRAM、
# 内核/vendor/dtbo/vbmeta/recovery。见 docs/GSI.md 第 5 节。
#
# 用法（在 lean-droid 仓根目录）：
#   ./scripts/gsi-lean-debugfs.sh <base.img> [输出目录]
# 需要 debugfs / e2fsck / gzip / sha256sum。不需要 root 挂载，
# 但写镜像需要对文件有写权限。

set -euo pipefail

BASE_IMG="${1:-}"
OUT_DIR="${2:-gsi-out}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -z "$BASE_IMG" ]; then
    echo "用法: $0 <base.img> [输出目录]" >&2
    exit 1
fi
for tool in debugfs e2fsck gzip sha256sum; do
    command -v "$tool" >/dev/null 2>&1 || { echo "错误：缺少工具 $tool" >&2; exit 1; }
done
[ -f "$BASE_IMG" ] || { echo "错误：找不到 $BASE_IMG" >&2; exit 1; }

mkdir -p "$OUT_DIR"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "[1/5] 检查 ext4 文件系统（只读）..."
e2fsck -n "$BASE_IMG"

echo "[2/5] 导出原 build.prop / hosts，生成 lean 版 build.prop..."
debugfs -R "dump /system/build.prop $WORK/build.prop.orig" "$BASE_IMG" 2>/dev/null
debugfs -R "dump /system/etc/hosts $WORK/hosts.orig" "$BASE_IMG" 2>/dev/null
cp "$WORK/build.prop.orig" "$WORK/build.prop.new"
{
    echo ""
    echo "# --- lean-droid (GSI 改包，见 docs/GSI.md) ---"
    echo "# 注意：framework 冻结补丁不在 GSI 里，见 docs/GSI.md“不能改的”。"
    cat "$REPO_ROOT/overlays/system/etc/lean.prop"
    echo "ro.lean.version=0.1-gsi"
    echo "ro.lean.base=lineage-21.0-20261109-arm64_bvN"
} >> "$WORK/build.prop.new"

echo "[3/5] 用 debugfs 写回（已有文件要先 rm，debugfs write 不覆盖）..."
printf "rm /system/build.prop\nwrite %s/build.prop.new /system/build.prop\n" "$WORK" | debugfs -w "$BASE_IMG" 2>&1 | grep -v "^debugfs" || true
printf "write %s/hosts.orig /system/etc/hosts.orig\n" "$WORK" | debugfs -w "$BASE_IMG" 2>&1 | grep -v "^debugfs" || true
printf "rm /system/etc/hosts\nwrite %s/hosts.lean /system/etc/hosts\n" "$REPO_ROOT/overlays/system/etc" | debugfs -w "$BASE_IMG" 2>&1 | grep -v "^debugfs" || true

echo "[4/5] 验证写回结果..."
debugfs -R "dump /system/build.prop $WORK/build.prop.check" "$BASE_IMG" 2>/dev/null
grep -q "ro.lean.version=0.1-gsi" "$WORK/build.prop.check" || { echo "错误：build.prop 里没找到 ro.lean.version" >&2; exit 1; }
grep -q "use_freezer=true" "$WORK/build.prop.check" || { echo "错误：build.prop 里没找到 use_freezer" >&2; exit 1; }
debugfs -R "dump /system/etc/hosts $WORK/hosts.check" "$BASE_IMG" 2>/dev/null
grep -q "0.0.0.0 doubleclick.net" "$WORK/hosts.check" || { echo "错误：hosts 里没找到 lean 拦截条目" >&2; exit 1; }
e2fsck -n "$BASE_IMG"
echo "验证通过：build.prop $(wc -c < "$WORK/build.prop.check") 字节，hosts $(grep -c "0.0.0.0" "$WORK/hosts.check") 条拦截。"

echo "[5/5] 打包 lean-system.img + 校验..."
cp "$BASE_IMG" "$OUT_DIR/lean-system.img"
gzip -kf "$OUT_DIR/lean-system.img"
( cd "$OUT_DIR" && sha256sum lean-system.img lean-system.img.gz > SHA256SUMS )
ls -lh "$OUT_DIR/"
cat "$OUT_DIR/SHA256SUMS"
echo ""
echo "注意：这个包只有 system.img（GSI），没有 boot / vendor / vbmeta / recovery。"
echo "刷机方法见 docs/GSI.md。不要声称它已在真机上验证过——v0.1 没有真机验证。"
