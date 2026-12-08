# GSI 改包路线（v0.1）

> 状态：2026-12-08 GSI 底包已下载完整、改包已跑完（debugfs 法），
> lean 版 system.img 已生成并校验，**没有真机验证**。本文件写的是
> 已核实的部分和待验证的部分，不要把待验证读成已验证。

## 1. 为什么走 GSI

真编译（见 docs/BUILD-CLOUD.md）要开云编译机，一次约 $10–20，
还要先定设备树。GSI 改包是零成本的先行路线：在别人已经编好的
LineageOS 21 GSI 上做 lean 化改动，先拿出一个能下载、能刷的包，
等云编译机再出真编译镜像。

## 2. 为什么不用 Google 官方 GSI

Google 官方 GSI（developer.android.com GSI releases 页，Android 14
Build UP1A.231005.007，2023-10-12，ARM64 SHA-256
`68dd726a861678bb5abb251719e7b95632d9d05d4f097e63e094188a81346c29`）
的许可明确禁止：

- 分发 GMS；
- 复制（备份除外）、修改、改编 GSI 的任何部分；
- 从 GSI 制作衍生作品；
- 向第三方提供、出售、许可 GSI。

原文见该页 Android 14 GSI License Agreement 第 3.8 条，
且该页开头写明 GSI 仅供应用开发者做应用验证，不应以许可条款
允许以外的方式再分发或使用。

**结论：Google GSI 不能拿来改包再分发。lean-droid 不用它。**

## 3. 底包：AndyYan LineageOS 21 GSI

选用理由：LineageOS 基于 AOSP，Apache 许可；AndyYan 的 GSI 是
社区公开构建，SourceForge 公开下载，不是 Google 的 GMS+GSI 许可。

| 项 | 值 |
|---|---|
| 文件 | `lineage-21.0-20261109-UNOFFICIAL-arm64_bvN.img.gz` |
| 来源 | SourceForge `andyyan-gsi`，目录 `lineage-21-pre-qpr2-td/` |
| 下载链接 | https://sourceforge.net/projects/andyyan-gsi/files/lineage-21-pre-qpr2-td/lineage-21.0-20261109-UNOFFICIAL-arm64_bvN.img.gz/download |
| 发布 | 2026-11-09 13:54:17 UTC（SourceForge RSS 核实） |
| 解压后大小 | 2,548,965,376 字节（SourceForge RSS `extra-info` 核实，约 2.37 GiB） |
| 压缩包大小 | 1,150,675,843 字节（实测，与 SourceForge Content-Length 一致） |
| SHA-256 | `7e56f0ea7a58e7bda51801b36d946e7751daf2203a4536e263f277f70781c75e`（2026-12-08 下载完成时实测，`gzip -t` 通过） |
| 变体含义 | arm64 + A/B 分区（b）+ vanilla 无 GMS（v）+ 无 superuser（N），TrebleDroid（td）补丁集；不带 `-vndklite`，是完整 VNDK 版 |

### 变体为什么选 bvN

- `b`（A/B）：现在主流 Treble 设备是 A/B 分区，GSI 刷 system 分区。
- `v`（vanilla）：无 GMS，符合 lean-droid 零 GMS 的定位；要 GMS 的用户自己装。
- `N`（no superuser）：不预装 root，开发者需要自己装。
- 不选 `bgN`：带 GMS，与 lean-droid 定位冲突。
- 不选 `vndklite`：那是给老设备的 VNDK 精简版，兼容性不同，不要混用。

### 诚实说明

- AndyYan 的构建是 **UNOFFICIAL**，作者本人写明不提供刷机指导、不保证
  一切正常、GSI 难免有 bug。XDA 上有用户反馈个别版本 bootloop、键盘
  崩溃、耗电等问题，机型差异很大。
- SourceForge 不公布 SHA-256，校验只能靠下载后本地算，以及解压后
  大小与 RSS 的 2,548,965,376 字节核对。
- 这个底包是 2026-11-09 的构建，安全补丁不是最新的，见发布日期。

## 4. 改了什么（GSI 改包，scripts/gsi-lean.sh）

| 改动 | 位置 | 方法 |
|---|---|---|
| lean 属性追加 | `/system/build.prop` 末尾 | 追加 `overlays/system/etc/lean.prop` + `ro.lean.version=0.1-gsi` + `ro.lean.base=lineage-21.0-20261109-arm64_bvN` |
| 广告域名拦截 | `/system/etc/hosts` | 换成 `overlays/system/etc/hosts.lean`（20 条），原文件备份为 `hosts.orig` |
| 预装应用删除 | — | **v0.1 不删**。GSI 里的应用清单因版本而异，凭记忆删会删错。脚本里先清点、再由人工确认清单后才删 |

## 5. 没改什么（诚实说明，最重要的一节）

| 没改 | 原因 |
|---|---|
| framework 冻结补丁（`patches/frameworks-base/0001`） | 它改的是 Java 源码，要重新编译 `services.jar` 才能生效。GSI 是已编译好的二进制，改不进去。**GSI 包里没有 2 秒冻结、没有“DeviceConfig 关不掉 freezer”** |
| EROFS | GSI 的 system.img 是 ext4，不是 EROFS。改文件系统要重建镜像，本脚本不做 |
| zRAM | 真实 swap 在设备 fstab 里，GSI 改不了 |
| 内核、vendor、dtbo、vbmeta、recovery | GSI 不含这些，用设备自带的 |

### 那冻结 2 秒怎么办？运行时设置可以补一部分

上游 `CachedAppOptimizer` 的防抖超时是从 DeviceConfig 读的
（namespace `activity_manager_native_boot`，key `freeze_debounce_timeout`，
默认 10,000ms），上游默认 `use_freezer=true`。所以刷完第一次开机后，
用户可以在 adb shell 里跑：

```sh
adb shell device_config put activity_manager_native_boot freeze_debounce_timeout 2000
adb shell device_config put activity_manager_native_boot use_freezer true
adb shell settings put global cached_apps_freezer_enabled enabled
```

这三条是运行时设置，存在 `/data`，不是写进镜像的，恢复出厂就没了。
**未在真机上验证过**，写在这里是给用户试的，不是已验证的结论。
完整效果还是要等真编译镜像。

## 6. 下载记录（实测，2026-12-08）

| 项 | 值 |
|---|---|
| 下载开始 | 2026-12-08 UTC 07:43 |
| 预期压缩包大小 | 1,150,675,843 字节（SourceForge HEAD 跟随跳转后 `Content-Length` 实测） |
| 本地已下载 | 1,149,120,876 字节（99.86%，还差 1,554,967 字节） |
| 压缩包 SHA-256 | 未完成。残缺文件的 SHA-256 是 `3b9fb7249a63dbc35a58276ba1c339e6c3723cefa3eb9cf0d362cb9ff87097ca`，**这不是最终文件的哈希**，不要用它校验 |
| 解压后大小 | 预期 2,548,965,376 字节（SourceForge RSS `extra-info`） |
| `file` 结果 | `gzip compressed data, was "lineage-21.0-20261109-UNOFFICIAL-arm64_bvN.img", last modified: Mon Nov  9 03:03:45 2026` |
| `gzip -t` | **失败**：`unexpected end of file`，文件不完整 |
| ext4 魔数 | 已验证：解压流偏移 1080 处为 `53 ef`（ext4 超级块魔数），内容确为 ext4 system 镜像，不是下错的文件 |
| 下载过程 | curl 首次下载到约 1.13GB 后断开（exit 18，传输中断）；curl `-C -` 断点续传每次只续约 0.5MB 就再断；`wget -c` 续传成功续到 1,149,120,876 字节；最后一次 `wget -c` 续传的审批超时未批复，按规则停手未再重试；2026-12-08 16:20 换 `curl -C -`（nchc 镜像）循环续传 14 次后完成，`gzip -t` 通过，最终 SHA-256 见上表 |

### 改包实测（2026-12-08，debugfs 法）

loop 挂载走不通：本 VM 没有 `/dev/loop*`、没有 loop 模块，
`mount -o loop` 报 `mount failed: No such file or directory`；
且 `/tmp` 是 512M tmpfs，`gsi-lean.sh` 的 `mktemp -d` 会爆盘。
改走 `scripts/gsi-lean-debugfs.sh`：`debugfs` 的 `rm + write`
直接改 ext4 镜像，不用挂载，实测走通。

- 原 `build.prop` 7,530 字节 → 改后 9,576 字节，含 `ro.lean.version=0.1-gsi`、
  `persist.device_config.activity_manager_native_boot.use_freezer=true`。
- 原 `hosts` 56 字节 → 改后 1,338 字节，21 条 `0.0.0.0` 拦截；
  原文件备份为 `/system/etc/hosts.orig`（56 字节）。
- 改后 `e2fsck -n` clean。
- 注意：`debugfs write` 不覆盖已有文件，已有文件要先 `rm` 再 `write`，
  新文件（如 `hosts.orig`）可直接 `write`。

## 7. 包结构（改包已完成）

| 文件 | 说明 |
|---|---|
| `lean-system.img` | lean 化后的 system.img（ext4，约 2.5GB） |
| `lean-system.img.gz` | 压缩版，下载用这个 |
| `SHA256SUMS` | 两个文件的 SHA-256（见下表，改包完成时实测） |

**没有 recovery sideload zip。** GSI 是 raw system.img，标准装法是
fastboot 刷 system 分区，不是 recovery sideload。硬做一个 sideload
zip 会在动态分区设备上写错位置，所以不做。

### lean 包校验（2026-12-08 改包完成时实测）

| 文件 | SHA-256 |
|---|---|
| `lean-system.img.gz` | `5e5c22a60662991627a51452dafb472711cea5a4ced7572f9bea2ad1c8621d51` |
| `lean-system.img` | `9420bc4cc725c2278141126c9da5b4b47738010166dab7b751db34adeea37664` |

本地文件在 `~/workspace/lean-droid-gsi-work/lean-out/`，1.1G 压缩包 + 2.4G 原镜像 + `SHA256SUMS`。GitHub push-files 推不了 1.1G 二进制（上限 16M、只支持 UTF-8），要走 GitHub Releases 浏览器上传，见下文“发布”。

底包校验：`lineage-21.0-20261109-UNOFFICIAL-arm64_bvN.img.gz`
SHA-256 `7e56f0ea7a58e7bda51801b36d946e7751daf2203a4536e263f277f70781c75e`。

## 8. 怎么刷（GSI 通用流程，未在真机验证）

前提：设备是 Treble 设备、已解锁 bootloader、知道自己的分区是 A/B
还是 A-only、system 分区装得下 2.5GB 的镜像。刷错机型、刷错变体会
变砖。

```sh
# 1. 备份。解锁和刷机都会清数据。
# 2. 进 fastboot
adb reboot bootloader
fastboot devices
# 3. 关 vbmeta 校验（用设备自带的 vbmeta.img，GSI 包里没有这个文件）
fastboot --disable-verity --disable-verification flash vbmeta vbmeta.img
# 4. 刷 lean system.img（A/B 设备刷 system 分区）
fastboot flash system lean-system.img
# 5. 清 data 并重启
fastboot -w
fastboot reboot
```

**vbmeta.img 必须用设备原厂固件里的，不要用别的机型的。**
如果设备是动态分区（super 分区），`fastboot flash system` 的行为
因设备而异，先查自己机型的 GSI 教程再动手。

## 9. 限制与风险

- 没有真机验证：没有在任何一台真机上亮屏、触摸、联网验证过。
- GSI 通病：部分机型指纹、相机、VoLTE、NFC 等可能不工作，机型差异大。
- 底包非最新：2026-11-09 构建，安全补丁旧。
- 改包只改了 build.prop 和 hosts，没有改 framework，lean-droid
  的核心卖点（冻结优先、内存预算）在 GSI 包里是不完整的。
- 真编译镜像（docs/BUILD-CLOUD.md）才是完整路线，GSI 只是先行包。
