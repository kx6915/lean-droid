# lean-droid

一个给爱捣鼓的开发者用的、精简开源的 Android 分支。不是从 0 到 1 写系统，而是改 Android。

> 定位：开源、非商业、只给开发者用。
> 目标：长期不卡、三端统一、系统不膨胀、零系统广告。
> 底座：AOSP / LineageOS，最小核心 + 自己改规则。

## 为什么改，不从零写

从零写要重写内核、驱动框架、ART、图形栈和应用生态，一个人 / 小团队做不到。
改 Android 只改上面那层：内核、HAL、ART 留着用，中间层做减法，框架层改管控规则，应用层换自己的。

参考：LineageOS、GrapheneOS、CalyxOS 都是这个路子。

## 四条硬原则

1. **系统默认是最小的**：功能是用户要了才长出来，不是出厂就塞满。
2. **系统分区只读**：EROFS 只读 + 压缩，系统永远不写用户数据。
3. **先冻住，再压缩，最后才杀**：内存超预算先 `onTrimMemory` 提醒，95% 冻结（SIGSTOP / cgroup freezer），再 zRAM 压缩，最后才按 `oom_adj` 优先级杀，杀之前必须已存盘快照。
4. **零系统广告**：系统里没有广告服务、没有分析上报、没有广告 ID，不给跨应用追踪。

## 系统瘦身目标（v0.1 硬指标）

- 系统分区目标 ≤ 2 GB（现在安卓正常 8–20 GB，Pixel 4 XL 64 GB 版系统占 25 GB，三星 Note 10+ 系统占 26.9 GB）
- 不用 A/B 双份全量系统：差分 OTA + 单系统 + 快照回滚，代替两份完整系统
- 开机系统服务合并，推送统一走系统通道，不允许每个应用自己常驻一个推送进程
- 预装只留拨号、短信、设置、文件、浏览器 5 个基础应用，其余全部按需下载

## 三端统一

同一个 APK，三种形态：手机单列、平板双列、电脑多窗口。
包格式还是 APK（保证兼容），外面加一层自适应 UI 描述，同一套代码、同一套包，三端自适应。

## 内存分级策略

| 压力 | 动作 |
|---|---|
| 80% 预算 | 通知应用 `onTrimMemory` 自行释放 |
| 95% 预算 | 冻结非关键应用分配，SIGSTOP，状态留在内存，CPU 0%，恢复快 |
| 100% 预算 | SIGSTOP 全部非前台，zRAM 压缩非活跃页 |
| 持续超限 | 按 `oom_adj` 从低优先级缓存进程开始杀，永不杀前台 / 可见 / 音乐 / 导航 |

杀不是不能杀，是不能先杀。

## 广告三层

- **系统层**：直接删。没有 `com.miui.systemAdSolution` / `com.miui.analytics` 这类组件，没有锁屏广告、文件夹广告、负一屏内容中心。
- **应用层**：关进沙盒。广告 SDK 跑在独立隔离进程，线程数 / 内存 / CPU 有硬上限，只允许前台展示，后台不许拉广告、不许上报。
- **追踪层**：没有广告 ID，默认 DNS 拦截已知广告域名，应用商店审核强制申报广告 SDK。

## 首选硬件

先只做 1–2 块板子，不追求全机型：

- 第一版：Pixel（LineageOS 设备树现成）或 RK3588 开发板
- 第二版：Raspberry Pi 5

先亮屏、能触摸、能联网、能装 APK，跑一个月看内存和帧率漂不漂，再谈三端。

## 文档

- 设计全文：`docs/DESIGN.md`
- 内存策略：`docs/MEMORY-POLICY.md`
- 路线图：`docs/ROADMAP.md`

## 许可证

GPL-3.0。AOSP 部分保留原 Apache-2.0。

## 代码（v0.1）

这个仓库里**不是全量 AOSP**，只有设计、manifest、补丁、overlay、脚本和占位设备树。原因：完整 LineageOS 21 同步约 150–200G、1,287 个 project，塞不进一个 GitHub 单仓，标准做法就是 manifest + patches + overlays + 脚本，同步时再从上游拉。

底座：LineageOS 21（`lineage-21.0`），AOSP `android-14.0.0_r67`。

```sh
git clone https://github.com/kx6915/lean-droid.git
cd lean-droid
./scripts/sync.sh ~/lean-droid-src        # repo init + local manifest + repo sync
./scripts/apply-patches.sh ~/lean-droid-src
./scripts/build.sh ~/lean-droid-src       # 占位目标，见下
```

仓库结构：

- `repo/manifests/lean-droid.xml` — local manifest：删 AdServices、加 lean-droid 自身，不改上游 manifest
- `patches/frameworks-base/0001-lean-freeze-first-memory-policy.patch` — 冻结优先：debounce 10s → 2s，DeviceConfig 关不掉 freezer（已在上游文件副本上 `git apply --check` 通过）
- `overlays/product/lean.mk` — 无 GMS、5 个基础应用、动态分区、EROFS、zRAM
- `overlays/system/etc/lean.prop`、`hosts.lean` — 系统属性与默认广告域名拦截
- `device/lean/generic/` — 占位设备树（Pixel / RK3588 二选一，未定）
- `scripts/` — 同步、打补丁、编译脚本，均带磁盘 / 内存检查
- `docs/BUILD.md` — 完整编译指南

**诚实说明**：没有做全量 `repo sync` 和编译，也没有刷机验证。本 VM 磁盘可用 138G、可用内存约 423M，完整同步要 150–200G、编译要 16G+ 内存，在本机不可行。`lean_generic` 是占位设备，没有内核和 vendor blobs，编不出可启动的镜像；第一台真机在 bring-up 时确定。详见 `docs/BUILD.md`。

## 刷机（给用户）

**现在没有可刷的包，不要直接刷。** v0.1 只有上面说的代码骨架，
GitHub Releases 里也没有任何可下载的安装包。

刷机用的指南和一键脚本已经写好了，等真机 bring-up 完成、有实测
过的包之后才能用：

- 完整刷机指南：`docs/FLASHING.md` — 从备份、解锁、首次安装、
  升级、回退官方到常见问题，每一步都有命令和预期输出。
  全程强调解锁清数据、刷错机型会变砖。Pixel 的部分是通用模板，
  未实测，需按具体机型代号替换；RK3588 的具体分区表还没写，
  等 bring-up 确定后再补。
- 一键刷机脚本：`scripts/flash-all.sh`（Linux / macOS）和
  `scripts/flash-all.bat`（Windows）— 解压 fastboot 包后双击就跑，
  脚本自己检查 fastboot、检查手机有没有连上、核对机型代号、
  校验每个 img 的 SHA256，按顺序刷 `dtbo`、`vbmeta`、`boot`、
  `vendor_boot`、`vendor_kernel_boot`（仅有该分区的机型）、
  `recovery`、`system`，最后清数据并重启。机型不对或校验失败
  就直接退出，不刷。脚本里的 `LEAN_DEVICE` 默认是模板值
  `panther`（Pixel 7），刷别的机型必须先改。
- 发版模板：`docs/RELEASES.md` — 每次发版必须附 fastboot 全量包、
  recovery 升级 zip、`SHA256SUMS`，缺一项就不发。
- 校验文件模板：`scripts/SHA256SUMS.example` — 只是格式示例，
  里面的哈希是占位符，不能用来刷机。

分发：主渠道 GitHub Releases，博客 my-place.us 只做落地页、
不直接托管大包，见 `docs/DISTRIBUTION.md`。

## 状态

v0.1 代码骨架阶段：设计文档 + 可打补丁、可同步、可编译的代码结构已进仓，未做全量编译，未做刷机验证。
