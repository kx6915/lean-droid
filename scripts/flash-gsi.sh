#!/bin/bash
# lean-droid GSI 刷机脚本（v0.1，未在真机验证）
#
# 刷的是 GSI 的 system.img（lean-system.img），不是 device 专属镜像。
# 前提：Treble 设备、已解锁 bootloader、A/B 分区、system 分区装得下
# 约 2.5GB 的镜像。刷错机型 / 刷错变体会变砖。
#
# 这个包里没有 vbmeta.img、boot.img、vendor.img、recovery.img。
# vbmeta 必须用设备原厂固件里的那一份，不要用别的机型的。
#
# 用法：把 lean-system.img（或 lean-system.img.gz 解压后）和本脚本、
# 设备原厂的 vbmeta.img 放在同一目录，手机进 fastboot 后运行：
#   ./flash-gsi.sh [lean-system.img] [vbmeta.img]
# 默认文件名：lean-system.img 和 vbmeta.img。

set -euo pipefail

IMG="${1:-lean-system.img}"
VBMETA="${2:-vbmeta.img}"

command -v fastboot >/dev/null 2>&1 || { echo "错误：找不到 fastboot，请先装 SDK Platform-Tools。" >&2; exit 1; }
[ -f "$IMG" ] || { echo "错误：找不到 $IMG（先把 lean-system.img.gz 解压）。" >&2; exit 1; }
[ -f "$VBMETA" ] || { echo "错误：找不到 $VBMETA。vbmeta.img 必须用设备原厂固件里的，不要用别的机型的。" >&2; exit 1; }

echo "=== lean-droid GSI 刷机（未在真机验证）==="
echo "system 镜像：$IMG"
echo "vbmeta：$VBMETA（设备原厂）"
echo ""
echo "警告：下面会刷 system 分区并清空 data，手机里的数据会全没。"
echo "确认已备份、确认机型和变体都对，再继续。"
read -r -p "输入 YES 继续，其他任意键退出： " ans
[ "$ans" = "YES" ] || { echo "已退出，没有刷任何东西。"; exit 0; }

echo "[1/5] 检查 fastboot 连接..."
fastboot devices
echo "[2/5] 关 vbmeta 校验（用设备原厂 vbmeta.img）..."
fastboot --disable-verity --disable-verification flash vbmeta "$VBMETA"
echo "[3/5] 刷 system（GSI，约 2.5GB，需要几分钟，不要拔线）..."
fastboot flash system "$IMG"
echo "[4/5] 清 data..."
fastboot -w
echo "[5/5] 重启..."
fastboot reboot
echo "完成。首次开机比较慢，耐心等。"
echo "开机后如需把冻结防抖改成 2 秒，见 docs/GSI.md 第 5 节的 device_config 命令。"
echo "如果卡 logo / bootloop，先查自己机型的 GSI 教程，不要反复刷。"
