# 发版模板（Releases）

每次发版都按这个模板填，不要缺项。缺校验文件、缺机型说明的
release 不要发。

## 发版表

| 机型代号 | 版本 | Android 版本 | 日期 | 大小 | SHA256 | 下载链接 |
|---|---|---|---|---|---|---|
| panther | v0.1 | 14 | YYYY-MM-DD | — | 见 SHA256SUMS | — |
| （每多一个机型加一行，不要把两个机型的包写在一行里） | | | | | | |

填表规则：

- **机型代号**：写代号，不只写商品名。`panther` 就是 Pixel 7，
  不要只写“Pixel 7”，因为 Pixel 7 和 Pixel 7 Pro（`cheetah`）
  的包不能混用。
- **版本**：`vX.Y` + 日期，例如 `v0.1-20261208`。同一个版本号
  不要发两次不同的包，发现问题就升版本号重发。
- **Android 版本**：写底座版本，例如 LineageOS 21 / Android 14。
- **大小**：写解压前的包大小，方便用户判断下载是否完整。
- **SHA256**：不要把 64 位哈希直接贴在表里占地方，写“见 SHA256SUMS”，
  并把 `SHA256SUMS` 文件随 release 一起发。
- **下载链接**：只链 GitHub Releases 的对应 release 页，不要链
  博客、不要链网盘、不要链论坛附件。

## 每个 release 必须附的文件清单

发版前逐项打勾，缺一项就不发：

- [ ] **fastboot 全量包**：`lean-droid-<版本>-<代号>-fastboot.zip`
  内含 `boot.img`、`dtbo.img`、`vbmeta.img`、`vendor_boot.img`、
  `vendor_kernel_boot.img`（仅有该分区的机型才有）、`recovery.img`、
  `system.img`、`SHA256SUMS`、`flash-all.sh`、`flash-all.bat`。
  解压后按 `docs/FLASHING.md` 第 3.1 节一键刷。
- [ ] **recovery 升级 zip**：`lean-droid-<版本>-<代号>.zip`
  在 recovery 里 `adb sideload` 用，不清 data。见 `docs/FLASHING.md` 第 4 节。
- [ ] **SHA256SUMS**：每行 `<sha256>  <文件名>`（两个空格），
  覆盖上面两个包里的每一个 img 和 zip。用 `sha256sum -c SHA256SUMS` 自查。
  模板见 `scripts/SHA256SUMS.example`，发版时用真实哈希替换占位符，
  不要把占位哈希发出去。
- [ ] **本 release 的说明**（写在 release 正文里，不是只写一句话）：
  - 适用机型（代号列表）
  - 基于的 LineageOS / AOSP 版本
  - 首次安装还是升级、是否需要清数据
  - 已知问题（实测过的才写，没测过的写“未实测”）
  - 回滚方法（对应机型的官方工厂镜像链接）
  - 刷机指南链接：`docs/FLASHING.md`

## v0.1 状态：暂无可下载刷机包

v0.1 只有设计文档、manifest、补丁、overlay 和脚本，**没有任何
可下载的刷机包**，GitHub Releases 里也是空的。不要把 v0.1 写成
“已可下载安装”。

v0.1 能拿到的是（见 `docs/BUILD.md`）：

- 设计文档、同步用的 local manifest、可打补丁的 patch、编译脚本
- 本文件和 `docs/FLASHING.md`、`scripts/flash-all.sh` /
  `scripts/flash-all.bat`：刷机流程和一键脚本的模板，
  等真机 bring-up 完成、镜像在真机上亮屏并跑通过之后才有
  实际的包可以填进上面的表。

## 发版检查（发版人自查）

- [ ] 包里的机型代号和表里写的一致，`flash-all.sh` 里的
  `LEAN_DEVICE` 也是这个代号。
- [ ] `SHA256SUMS` 是用真实文件算出来的，不是复制旧版的。
- [ ] fastboot 包和 recovery zip 是同一天、同一源码编出来的，
  不要混用不同版本的 img 和 zip。
- [ ] 已在对应机型上实测过首次安装和升级（至少各一次），
  没实测过的机型不要写进表里。
- [ ] 博客 my-place.us 的下载页只链 GitHub Releases，不直接贴包
  （见 `docs/DISTRIBUTION.md`）。
