# 分发（Distribution）

## 决定（2026-12-08，用户授权主 agent 全权决定）

- **主渠道：GitHub Releases**（`kx6915/lean-droid`）。
  刷机包、OTA 包、校验文件全部放在 GitHub Releases，不放在别处。
- **博客 my-place.us：只做介绍页 / 落地页 / 下载页**，页面上只放链接，
  跳转到 GitHub Releases，不直接托管几百 MB 的刷机包 / OTA 包。
- 原因：my-place.us 是 iFastNet / VistaPanel 免费主机，仅建站用，
  存储和带宽有限；之前已有 TLS 握手被家宽带重置、在线拉取失败的
  问题。把大包放上去既不可靠，也会拖垮博客本身。

## v0.1 阶段：没有可下载的刷机包

v0.1 只有设计文档、manifest、补丁、overlay 和脚本，没有可刷的
镜像，没有 OTA 包，GitHub Releases 里也没有任何可下载的安装包。
不要把 v0.1 写成“已可下载安装”——它不是。

v0.1 能拿到的是：

- 设计文档（`docs/DESIGN.md`、`docs/MEMORY-POLICY.md`）
- 同步用的 local manifest（`repo/manifests/lean-droid.xml`）
- 可打补丁的 patch（`patches/`，已在上游文件副本上 `git apply --check` 通过）
- 编译脚本（`scripts/`，见 `docs/BUILD.md`）

想用 v0.1 的开发者请按 `docs/BUILD.md` 自己同步、打补丁、编译，
不要等一个现成的下载链接。

## 未来有可刷镜像后

只有在真机 bring-up 完成、镜像在真机上亮屏并跑通过之后，才：

1. 把镜像（fastboot 包 / recovery 包）和 OTA 包发到 GitHub Releases，
   每个 release 附 `SHA256SUMS` 和签名校验说明（见下）。
2. 在博客 my-place.us 上加下载页，页面只写介绍、机型、版本号、
   已知问题，并链接到对应的 GitHub Release，**不直接贴包、不托管包**。
3. 每个 release 写明：适用机型、基于的 LineageOS / AOSP 版本、
   是否需要清数据、回滚方法。

## 签名校验（GitHub Releases）

每个 release 至少提供：

- 镜像 / OTA 包本身（`.img` / `.zip`）
- `SHA256SUMS`：每行 `<sha256>  <文件名>`，用下面的命令自查：

```sh
sha256sum -c SHA256SUMS
```

- 校验不通过不要刷。文件名、大小、SHA256 有任何一项对不上，
  都按“包已损坏或被篡改”处理，重新下载，不要强行刷入。

（签名方式待 bring-up 时定：优先用发布者 GPG 签名 `SHA256SUMS.asc`；
在定下来之前，本文件不编造一个不存在的密钥指纹。）

## 安装方式

分两类，写清楚，不混在一起。

### 开发者：fastboot / recovery 刷机

- 前提：已解锁 bootloader、已备份原系统和个人数据、知道自己机型的
  fastboot / recovery 操作。解锁会清数据，不同机型流程不同，
  按机型官方流程操作，不要凭记忆写命令。
- 标准流程（真机 bring-up 完成后，以对应 release 的说明为准，
  下面的分区名只是示意，不要直接照抄）：

```sh
# 1. 核对 SHA256（见上）
sha256sum -c SHA256SUMS
# 2. 进 fastboot，刷入对应分区（以 release 说明为准）
fastboot flash boot boot.img
fastboot flash system system.img
# 3. 重启
fastboot reboot
```

- 也可以走 recovery 刷入 OTA `.zip`（以 release 说明为准）。
- 刷之前先读 release 里的“已知问题”和“回滚方法”，不要跳过。

### 普通用户：不要碰

- lean-droid 是给爱捣鼓的开发者用的开源系统，不是给普通用户
  日常使用的成品系统。
- 普通用户不要刷机：没有 GMS，没有应用商店保底，没有售后，
  微信 / 支付宝 / 银行 App 不保证能用，出了问题只能自己修。
- 如果只是好奇，等以后有稳定版、有真机实测报告再看，不要拿
  主力机试。

## 变砖风险提示

- 刷机有变砖风险：刷错机型、刷错分区、中途断电、包校验不通过
  还强行刷，都可能导致无法开机、数据全丢，甚至需要返厂修。
- 解锁 bootloader 通常会失去保修、清掉全部数据，且可能让
  部分银行 / 支付类应用无法使用。
- 刷之前必须备份，刷错了不要反复乱刷，先按 release 里的回滚
  方法恢复出厂镜像；恢复不了就停手，不要继续试。
- 本项目不提供“包赔变砖”的承诺。开发者自己对自己的设备负责。
