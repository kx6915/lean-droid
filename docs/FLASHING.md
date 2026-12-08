# 刷机指南（给刷机用户）

> **先读完这一整页，再动手。不要只看一半就刷。**
>
> **状态（2026-12-08，诚实说明）：lean-droid v0.1 还没有可刷的镜像。**
> 这个仓库现在只有设计、manifest、补丁、overlay 和脚本，没有真机实测
> 过的分区表，也没有发布过任何 fastboot 包或 recovery zip。
> 下面写的是**按 LineageOS 标准流程整理的通用模板**，机型、分区、
> 底包版本都要按你手里那台机的具体代号替换。Pixel 的部分是通用
> 模板，**未实测**；RK3588 开发板的部分本文件不写具体分区名，
> 等 bring-up 确定后再补。不要拿主力机试，不要跳过备份。

## 0. 一句话：你要下载什么

刷机用户只需要两种包，**不要自己去拼七八个文件**：

| 包 | 用途 | 里面有什么 |
|---|---|---|
| fastboot 全量包 | 第一次安装 | `boot.img`、`dtbo.img`、`vbmeta.img`、`vendor_boot.img`、`vendor_kernel_boot.img`（仅 Pixel 7 系列等部分机型有）、`recovery.img`、`system.img`、`SHA256SUMS`、`flash-all.sh` / `flash-all.bat` |
| recovery 升级 zip | 以后升级 | 一个 `.zip`，在 recovery 里用 `adb sideload` 刷，不清 data |

每次发版必须同时有这两个包 + `SHA256SUMS`，见 `docs/RELEASES.md`。
只下一个 zip、只下一个 img、或者从论坛随便找一个别人发的包，都不要刷。

机型代号决定一切。Pixel 7 是 `panther`、Pixel 7 Pro 是 `cheetah`、
Pixel 7a 是 `lynx`、Pixel 6 是 `oriole`、Pixel 6 Pro 是 `raven`、
Pixel 6a 是 `bluejay`、Pixel 5 是 `redfin`、Pixel 5a 是 `barbet`。
一个机型的包刷到另一个机型上，就是跨机型刷机，会变砖。
下载前先在手机 `设置 > 关于手机 > 型号` 里核对，再去下载页核对代号。

## 1. 下载前检查清单

全部打勾再继续，缺一项就停手：

- [ ] **已备份**。解锁和首次安装会清空全部数据，照片、聊天记录、
      账号、验证码器都要另外备份。刷机不是“升级”，是“清空重装”。
- [ ] **底包版本对**。每个机型的安装指南都会写“必须先在哪个版本的
      官方系统上才能刷”。底包版本不对会装失败、崩溃甚至永久损坏。
      以你要刷的那个 release 的说明为准，不要凭记忆。
- [ ] **电量 50% 以上**，最好充满。刷机中途断电是最常见的变砖原因。
- [ ] **数据线能传数据**，不是只能充电的线。刷机中途不要碰线、不要碰电脑。
- [ ] **电脑上有 Platform-Tools**（Google 官方的 adb / fastboot），
      Windows 还要装好对应机型的 USB 驱动。不要用网上来路不明的
      “一键 ADB 安装包”，版本旧了可能不兼容新设备。
- [ ] **知道自己的机型代号**，并且下载的包就是这个代号的。
- [ ] **已移除 Google 账号**（LineageOS 官方指南的要求，避免刷完后
      Factory Reset Protection 出问题）。刷完再重新登录。
- [ ] **SHA256 对得上**（见第 2 节）。对不上不要刷。

### 1.1 校验 SHA256

下载完先校验，不要直接刷。文件名、大小、SHA256 有任何一项对不上，
都按“包已损坏或被篡改”处理，重新下载，不要强行刷。

```sh
# 在包所在目录里跑，SHA256SUMS 是随包一起发的
cd lean-droid-<版本>-<代号>-fastboot
sha256sum -c SHA256SUMS
```

预期输出是每一行都是 `OK`，例如：

```
boot.img: OK
dtbo.img: OK
system.img: OK
```

出现任何一个 `FAILED` 就停手，删掉重下，不要继续。

Windows 没有 `sha256sum`，用系统自带的 `certutil` 逐个核对，
或者装 Git for Windows 后用里面带的 `sha256sum`：

```bat
certutil -hashfile boot.img SHA256
```

把输出的哈希值和 `SHA256SUMS` 里那一行人工比对，一致才能继续。

## 2. 解锁 bootloader

> **警告：解锁会清空手机上全部数据，并可能失去保修。**
> 部分银行 / 支付类应用在解锁后可能无法使用。这是刷机本身的代价，
> 不是 lean-droid 能绕过的。

只做一次，以后不用重复解锁。

### 2.1 手机上准备

1. `设置 > 关于手机 > 版本号`，连续点 7 次，直到提示已开启开发者选项。
2. 回到 `设置 > 系统 > 开发者选项`，打开下面两项：
   - **OEM 解锁**（允许通过 fastboot 刷机）
   - **USB 调试**（允许开机状态下用电脑控制手机）
3. 手机连电脑，手机上弹出 USB 调试授权时点“允许”。如果点慢了
   电脑上会报错，重新跑一次命令即可。

### 2.2 电脑上操作

```sh
# 1. 确认 adb 能看到手机（开机状态）
adb devices
# 预期输出：列出一行 "<序列号>  device"
# 如果是 unauthorized，先在手机上点允许，再跑一次

# 2. 重启进 fastboot / bootloader
adb -d reboot bootloader

# 3. 确认 fastboot 能看到手机
fastboot devices
# 预期输出：列出一行 "<序列号>  fastboot"
# 看不到就停手，见第 6 节“fastboot devices 看不到”

# 4. 解锁（Pixel 和多数机型）
fastboot flashing unlock
```

第 4 步之后，**手机上会弹出确认界面**，用音量键选
`Unlock the bootloader`，按电源键确认。手机会清空数据并重启，
第一次重启比较慢，是正常的。

解锁后不要急着刷，先确认：

```sh
fastboot flashing get_unlock_ability
# 或者
fastboot oem device-info
# 预期里应有 unlocked: yes 一类的字样（不同机型措辞不同）
```

小米 / 华为 / 三星等机型的解锁流程和 Pixel 不一样，有的有官方
解锁申请、有等待期、有专用工具。**不要把 Pixel 的命令照搬到
别的品牌上**，按那个品牌官方的解锁流程走。lean-droid v0.1
只写 Pixel 通用模板，其他品牌等 bring-up 时按机型补。

## 3. 首次安装

有两条路线，**选一条，不要两条混着来**。

- **路线 A（推荐给第一次刷的人）：fastboot 全量包 + `flash-all` 脚本。**
  解压、双击脚本、等它跑完。脚本会自己校验、按顺序刷、最后重启。
- **路线 B（LineageOS 标准路线）：先刷 recovery，再 `adb sideload` 刷 zip。**
  步骤多一点，但和官方文档一致，出问题时更容易定位是哪一步。

两条路线的最终结果是一样的，选你看得懂的那条。

### 3.1 路线 A：fastboot 全量包，一键刷

适用：第一次安装，有完整的 fastboot 包。

```sh
# 1. 解压 fastboot 包，cd 进去（包里应有 flash-all.sh / flash-all.bat）
cd lean-droid-<版本>-<代号>-fastboot

# 2. 先校验（第 1.1 节，没校验不要往下走）
sha256sum -c SHA256SUMS

# 3. 手机进 fastboot（开机状态下）
adb -d reboot bootloader
fastboot devices
# 预期：能看到一行 "<序列号>  fastboot"

# 4. 一键刷（Linux / macOS）
./flash-all.sh
# Windows：双击 flash-all.bat，或在命令行里跑 flash-all.bat
```

`flash-all.sh` / `flash-all.bat` 做的事（见 `scripts/flash-all.sh`
开头的注释，脚本本身就是文档）：

1. 检查 `fastboot` 在不在，不在就退出。
2. 检查 `fastboot devices` 能不能看到手机，看不到就退出。
3. 读 `fastboot getvar product` 的机型代号，和脚本里的
   `LEAN_DEVICE` 比对。**不对就退出，不让跨机型刷。**
   脚本里的 `LEAN_DEVICE` 默认是模板值 `panther`（Pixel 7），
   刷别的机型必须先改这个变量，不要直接跑。
4. 校验每个 img 的 SHA256，对不上就退出。
5. 按顺序刷：`dtbo`、`vbmeta`、`boot`、`vendor_boot`、
   `vendor_kernel_boot`（仅 Pixel 7 系列等有这个分区的机型才有，
   没有这个文件的包会跳过并提示）、`recovery`、`system`。
   **哪些是 Pixel 通用、哪些要按机型替换，脚本里用变量和注释标明了。**
   不要自己改顺序。
6. 清数据：`fastboot -w`（首次安装必须清，跨大版本也建议清）。
   脚本默认会清，跑之前会先打印警告并等 5 秒，给你 Ctrl-C 的机会。
7. `fastboot reboot`，重启进新系统。首次开机比较慢，耐心等，
   不要中途拔线、不要长按电源。

**中间任何一步失败，脚本会立刻停住，并打印是哪一步失败。**
不要在失败后反复点脚本，先看错误信息，见第 6 节。
不要在失败后换一个命令继续刷，先弄清楚上一步为什么失败。

手动逐条刷的等价命令（只在你明确知道自己在干什么时用，
平时用脚本）：

```sh
fastboot flash dtbo dtbo.img
fastboot flash vbmeta vbmeta.img
fastboot flash boot boot.img
fastboot flash vendor_boot vendor_boot.img
# Pixel 7 系列等有 vendor_kernel_boot 分区的机型才有下面这行，没有就不要跑
fastboot flash vendor_kernel_boot vendor_kernel_boot.img
fastboot flash recovery recovery.img
fastboot flash system system.img
fastboot -w
fastboot reboot
```

### 3.2 路线 B：先刷 recovery，再 sideload zip

适用：你手里只有 recovery 镜像 + LineageOS / lean-droid 的 zip，
或者你想按官方文档一步一步来。

```sh
# 1. 手机进 fastboot
adb -d reboot bootloader
fastboot devices

# 2. 刷 recovery 和必要的 img（以你要刷的那个 release 的说明为准，
#    下面是 Pixel 通用模板，不要照搬到别的机型）
fastboot flash dtbo dtbo.img
fastboot flash vbmeta vbmeta.img
fastboot flash recovery recovery.img
fastboot flash boot boot.img
fastboot flash vendor_boot vendor_boot.img
# Pixel 7 系列等有 vendor_kernel_boot 分区的机型才加下面这行
fastboot flash vendor_kernel_boot vendor_kernel_boot.img
```

3. 用音量键选 `Recovery`，按电源键进 recovery。
   进到 recovery 界面后，先做 **Factory Reset > Format data / factory reset**，
   把旧数据清掉（首次安装必须清，否则旧加密数据会让新系统起不来）。

4. 在 recovery 里选 `Apply Update > Apply from ADB`，然后在电脑上跑：

```sh
adb -d sideload lean-droid-<版本>-<代号>.zip
```

**注意：sideload 卡在 47% 是正常的。** 很多教程都写过，卡在 47%
但手机已经跳转回 Recovery 界面，也算成功。不要在 47% 的时候
拔线、不要反复重刷，等它自己跳回 recovery 菜单，再看 recovery
上是不是显示安装完成。

5. 装完后如果还需要装别的附加包（lean-droid 默认没有 GMS，
   不需要装 GApps；如果你自己要装别的附加包，也是在这一步
   用同样的 `adb -d sideload <附加包>.zip`），装完选
   `Reboot system now` 重启。

6. 首次开机比较慢，耐心等。

### 3.3 首次开机后核对

开机后先核对三件事，都对了再开始用：

- `设置 > 关于手机 > lean-droid 版本` 和你下载的版本号一致。
- Wi-Fi、移动数据、电话、相机、触摸都正常。
- `设置 > 关于手机` 里的机型代号和你刷的包一致。

有任何一项不对，先不要装应用、不要登录账号，先看第 6 节，
或者按第 5 节回退官方。

## 4. 升级（已经装了 lean-droid，想升新版）

升级**不清 data**，不要跑 `fastboot -w`，不要跑 `flash-all.sh`。

标准做法是 recovery sideload：

```sh
# 1. 下载新版的 recovery 升级 zip + SHA256SUMS，先校验
sha256sum -c SHA256SUMS

# 2. 手机进 recovery
adb reboot recovery

# 3. recovery 里选 Apply Update > Apply from ADB
# 4. 电脑上跑
adb -d sideload lean-droid-<新版本>-<代号>.zip
# 卡在 47% 但手机跳回 recovery 菜单，也算成功（同第 3.2 节）

# 5. recovery 里选 Reboot system now
```

以后如果有了 OTA（系统内更新），升级就更简单：`设置 > 系统更新`
里直接下载安装，重启即可，不用电脑。OTA 有没有、什么时候有，
以 release 说明为准，v0.1 还没有 OTA。

升级前也备份一次。虽然升级不清 data，但升级失败还是可能丢数据，
不要赌。

## 5. 回退官方（想回到出厂系统）

刷机前就应该先知道回退方法，不要等变砖了才找。

1. 去手机品牌官方下载对应机型的**工厂镜像**（Pixel 去 Google
   官方工厂镜像页，小米 / 一加去各自官方论坛或下载站）。
   工厂镜像通常也是一个压缩包，里面含 bootloader、radio、boot、
   system、vendor 等 img 和一个 `flash-all` 脚本。
2. 解压后按官方说明跑它的 `flash-all` 脚本（会清数据，先备份）。
   不要用 lean-droid 的 `flash-all.sh` 去刷官方镜像，两个包的
   文件清单不一样。
3. 刷完重启，进官方系统，重新锁 bootloader 的步骤**不要自己猜**，
   按官方说明走。锁错了可能导致无法开机。

lean-droid 的 release 页上会贴对应机型的官方工厂镜像链接占位，
具体链接以 release 说明为准。本文件不贴一个会过期的链接。

**回退不了就停手。** 不要反复换包、换命令乱刷。先把手机停在
fastboot 界面，记下最后一次的报错原文，再去找对应机型的
官方文档或社区求助。乱刷只会把小问题刷成大问题。

## 6. 常见问题

### fastboot devices 看不到手机

- 换一根能传数据的数据线，换一个 USB 口（不要用扩展坞）。
- Windows：检查驱动装了没有，设备管理器里有没有带感叹号的设备。
- 手机是不是真的在 fastboot 界面？开机状态下 `fastboot devices`
  是看不到的，要先 `adb -d reboot bootloader` 或关机后
  按住音量下 + 电源进 fastboot。
- `adb devices` 能看到但 `fastboot devices` 看不到，大多是驱动问题，
  不是手机坏了。

### adb devices 显示 unauthorized

手机上没点 USB 调试授权。拔线重插，手机上弹出授权框时点“允许”，
再跑 `adb devices`。如果一直不弹，关掉开发者选项里的 USB 调试
再打开一次，或者换一台电脑试。

### SHA256 校验失败

不要刷。删掉重下，换个网络、换个浏览器下。反复失败就换一个
release 版本，不要改 `SHA256SUMS` 文件去“让它通过”——
改校验文件等于把门锁拆了。

### 刷机脚本提示机型代号不对

停手。你下载的包和手里的手机不是同一个代号，刷了会变砖。
重新核对 `设置 > 关于手机 > 型号` 和下载页的代号，重新下载。
不要改脚本里的 `LEAN_DEVICE` 去“让它通过”，除非你 100% 确定
手里的机型就是那个代号，只是脚本读错了（这种情况极少）。

### sideload 卡在 47%

正常。等它自己跳回 recovery 菜单，看到安装完成的提示再重启。
不要拔线，不要重刷。

### 卡在开机 logo，进不了系统

- 先等 10 分钟，首次开机本来就慢。
- 还进不去：进 recovery，做一次 Format data / factory reset，
  再重启。首次安装没清数据最容易卡在这里。
- 还是不行：按第 5 节回退官方，不要反复刷同一个包。

### 进不了 recovery

- 关机后按住对应机型的按键组合进 recovery（Pixel 一般是
  音量下 + 电源进 fastboot，再用音量键选 Recovery）。
- `fastboot reboot recovery` 和 `adb reboot recovery` 在某些机型上
  会被忽略、直接正常开机，这种情况下必须用物理按键，不要反复跑命令。
- 拔掉 USB 线再按组合键，有些机型插着线会进联网恢复而不是标准 recovery。

### 刷错机型了怎么办

立刻停手，不要再刷任何东西，不要重启。停在 fastboot 界面，
按第 5 节回退官方工厂镜像。如果已经重启且开不了机，先试
fastboot 还能不能进，能进就有救；fastboot 都进不去就不要
自己拆机，先找官方售后或对应机型的救砖文档。

### 升级后某个应用打不开

先清那个应用的缓存和数据，不要直接恢复旧的系统数据备份。
不要用 Titanium Backup 之类的工具恢复系统数据，那样一定会
把新系统弄坏。只恢复你自己的文件（照片、文档），不要恢复系统设置。
