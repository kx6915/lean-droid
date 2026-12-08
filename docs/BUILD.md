# 编译指南（v0.1）

## 先说清楚：这个仓库里没有全量 AOSP

lean-droid 仓里只有设计、manifest、补丁、overlay、脚本和占位设备树，
没有全量 Android 源码。原因：

- 完整 LineageOS 21 同步约 150–200G，1,287 个 project，不可能塞进一个
  GitHub 单仓（GitHub 单仓也放不下），标准做法就是 manifest + patches +
  overlays + 脚本，同步时再从上游拉。
- 本 VM 也做不了全量编译：2026-12-08 实测磁盘可用 138G、可用内存约
  423M（`free -m`）、4 核。同步要 150–200G 磁盘，编译要 16G+ 内存。
  所以本 VM 只做了设计和补丁的 `git apply --check` 验证，**没有做全量
  repo sync，没有做 lunch 编译，没有刷机验证**。下面写的是在一台
  合格的编译机上的标准流程，不是本机已跑通过的记录。

## 硬件要求（编译机）

- Ubuntu 22.04 LTS（LineageOS 21 官方要求，其他发行版自行处理依赖差异）
- CPU：8 核以上为宜，4 核能编但很慢
- 内存：16G 是最低线，32G 推荐；低于 16G 时 `scripts/sync.sh` 和
  `scripts/build.sh` 会直接拒绝执行
- 磁盘：300G+ 空闲（同步 150–200G + 编译输出 + ccache）
- 网络：能访问 github.com 和 android.googlesource.com

## 依赖（Ubuntu 22.04）

按 LineageOS 官方 build 指南装依赖（`build-essential`、`git`、
`repo` 所需的 python3 等），再加 `curl`、`bc`、`bison`、`flex` 等
AOSP 构建依赖。具体清单以 LineageOS 21 官方文档为准，本指南不
复制一份会过期的清单；装完确认 `java -version`、`python3 --version`
、`git --version` 均可用。

## 1. 同步

```sh
git clone https://github.com/kx6915/lean-droid.git
cd lean-droid
./scripts/sync.sh ~/lean-droid-src
```

脚本做的事（`set -euo pipefail`，磁盘 <200G 或内存 <16G 直接退出）：

1. 检查磁盘和内存
2. 没有 `repo` 就装到 `~/.local/bin`
3. `repo init -u https://github.com/LineageOS/android.git -b lineage-21.0`
4. 把 `repo/manifests/lean-droid.xml` 拷到
   `~/lean-droid-src/.repo/local_manifests/lean-droid.xml`
5. `repo sync -c --no-clone-bundle --no-tags`

同步后 `~/lean-droid-src/vendor/lean` 就是本仓的内容。

本地 manifest 的原理见 `repo/manifests/lean-droid.xml` 开头的注释：
上游 manifest 不动，local manifest 用 `<remove-project>` 删掉
AdServices、用 `<project>` 加上 lean-droid 自身。

## 2. 打补丁

```sh
./scripts/apply-patches.sh ~/lean-droid-src
```

按文件名顺序打，失败即停。当前只有一个补丁：

- `patches/frameworks-base/0001-lean-freeze-first-memory-policy.patch`
  —— CachedAppOptimizer 冻结优先：debounce 10s → 2s，
  DeviceConfig 关不掉 freezer，只有 Settings.Global 显式 disabled 才关。
  验证方法见 `patches/README.md`（已在上游文件副本上 `git apply --check` 通过）。

## 3. 编译

```sh
./scripts/build.sh ~/lean-droid-src
```

脚本做的是：

```sh
source build/envsetup.sh
lunch lean_generic-userdebug
m -j$(nproc)
```

**注意，占位警告**：`lean_generic` 是占位设备，没有内核、没有 vendor
blobs、没有 fstab，今天 lunch 它编不出可启动的镜像，这是 v0.1 的
预期状态。第一台真机（Pixel 或 RK3588 二选一）在 bring-up 时确定，
到时把 `lean_generic.mk` / `BoardConfig.mk` 换成真设备树，并把本
脚本的 lunch 目标换掉。

另外还有一个已知缺口：manifest 删了 AdServices，但
`build/make` 的 `base_system.mk` 第 52 行还列着 `com.android.adservices`，
不补这一处编译会失败。该补丁是 TODO，见 `patches/README.md`，
写之前必须先核实 `base_system.mk` 的准确行号。

## 4. 刷机（真机 bring-up 之后才适用）

v0.1 没有可刷的镜像，这一步目前是空的。bring-up 完成后标准流程是：

```sh
fastboot flash boot out/target/product/<device>/boot.img
fastboot flash system out/target/product/<device>/system.img
# 具体分区按真设备的 dynamic partitions 表来，不要凭记忆写
fastboot reboot
```

刷机前必须备份原系统，解锁 bootloader 会清数据、可能失去保修，
按设备官方流程操作。

## 验证清单（给后来人）

- [ ] `repo sync` 在编译机上完整通过
- [ ] `git apply --check` 全部补丁通过（本机已在副本上验证过 0001）
- [ ] `lunch <真设备>-userdebug` 成功
- [ ] `m` 编译通过，system.img ≤ 2GB 目标
- [ ] 真机亮屏、触摸、联网、能装 APK
- [ ] 跑 30 天，内存 / 帧率不漂移（见 docs/MEMORY-POLICY.md）
