# 云编译机评估（草稿，未执行，未花钱）

> 状态：2026-12-08 评估草稿。**没有开过机器，没有花过钱。**
> 下面是公开价目 + 既往账目核对后的估算，等用户决定是否开。
> 体验金归属未核实，见“风险”一节，开之前必须先核对。

## 1. 为什么需要云编译机

- 本 VM：磁盘可用 138G，内存总量 7.8G、可用约 423M，4 核。
  完整 LineageOS 21 同步约 150–200G、编译需 16G+ 内存。
  在本机全量同步 + 编译几乎一定 OOM / 爆盘，不要试。
- 目标：一次能编出可启动的 lean-droid 镜像（Pixel 或 RK3588 真机其一）。

## 2. 推荐配置

| 项 | 值 |
|---|---|
| 云 | AWS EC2，Index Zero 账号 974771260907 |
| 实例 | c6i.4xlarge：16 vCPU / 32 GiB 内存（x86_64，Intel Xeon 8375C） |
| 备选 | c6a.4xlarge：16 vCPU / 32 GiB，$0.6120/h（us-east-1），略便宜；m6i.4xlarge：16 vCPU / 64 GiB，内存更宽裕，约 $0.768/h，首次编译更稳 |
| 系统 | Ubuntu 22.04 LTS |
| 磁盘 | gp3 300 GB（同步 150–200G + 编译输出 + ccache，300G 是底线，400G 更稳） |
| 网络 | 能访问 github.com、android.googlesource.com；首次同步下载 150–200G，注意流出流量费 |

## 3. 成本估算（公开价，us-east-1，Linux 按量）

价目来源：AWS 公开价目表（2026-12-06/07 快照，多家比价站一致）。

| 项 | 单价 | 备注 |
|---|---|---|
| c6i.4xlarge 按量 | $0.6800 / 小时 | us-east-1，Linux。Spot 约 $0.40–0.58/h（7 天中位，各 AZ 不同），可省 20–40%，但可能被中断，只适合同步 + 可断点续编 |
| gp3 300 GB | $0.08 / GB·月 = $24.00 / 月 | 按实际挂载天数算：跑 3 天约 $2.40；跑 7 天约 $5.60 |
| 流出流量 | 前 100 GB/月免费，超出约 $0.09/GB | 同步是流入（免费），主要是下载镜像到本地的流出：一个 2–3GB 的镜像包约 $0.20–0.30 |

### 一次完整构建的账（估算）

- repo sync：1–2 小时（视网络）
- 首次全编：16 核约 4–8 小时（LineageOS 21 常规量级，含 ccache 冷启动）
- 调试 + 重编：预留 4–8 小时
- 合计机器运行：约 12–24 小时

| 场景 | 费用估算 |
|---|---|
| 12 小时一次成 | 12 × $0.68 = $8.16 + 磁盘约 $1.20 + 流量约 $0.30 ≈ **$9.70** |
| 24 小时含调试 | 24 × $0.68 = $16.32 + 磁盘约 $2.40 + 流量约 $0.30 ≈ **$19.00** |
| 3 次尝试（24h × 3） | 约 **$57** |

## 4. 体验金能不能抵（未核实，关键）

既往账目（2026-11-11 复核）：

- Index Zero（974771260907）名下无任何额度，剩余 **$0**。
- 管理账号（459762760905）6 笔合计发行 $200.00，全部 2026-10-23 起、2027-10-23 到期；2026-11-11 复核剩余 **$194.84**（Free Tier 那笔已用 $5.16、剩 $94.84，5 笔 $20 一分未动）。
- 5 笔 $20 能否抵对应服务外未证实，勿直接把 $200 当通用池。

**开之前必须核对（不核对不开）：**

1. Index Zero 是不是组织成员账号、账单由管理账号代付？如果是，管理账号的体验金能否抵成员账号的 EC2 费用？
2. 5 笔 $20 体验金的适用服务范围（有的只抵特定服务）。
3. 区域限制策略（管理账号 p-3sd1bvyg，Index Zero 有 RegionFloor 例外）允不允许在 us-east-1 / ap-southeast-2 开 c6i.4xlarge。
4. 在管理账号 / Index Zero 控制台看当前剩余体验金和到期日（到期 2027-10-23，2027-10-18 已有定时任务停全部 AWS 机器）。

**如果体验金抵不了 Index Zero 的 EC2，24 小时一次构建就是约 $19 真金白银，按量计费不停机就一直扣。**

## 5. 区域选择（未核实）

- 价目以 us-east-1（弗吉尼亚）为准：c6i.4xlarge $0.68/h。
- 悉尼 ap-southeast-2 的同型价格通常高于 us-east-1（约 $0.80+/h 量级，以控制台实时价为准），但离用户更近、同步下载可能更快。
- 选哪个区，先看区域限制策略允许哪个区，再看控制台实时价，不要凭记忆选。

## 6. 开机步骤（草稿，待用户批准后才执行）

```sh
# 1. 在 Index Zero 控制台开实例（不要用命令行先开，等用户点头）
#    类型 c6i.4xlarge，Ubuntu 22.04，gp3 300 GB，安全组只放自己的 SSH
# 2. SSH 进去，装依赖（按 LineageOS 21 官方文档）
sudo apt update && sudo apt install -y bc bison build-essential ccache curl \
  flex g++-multilib gcc-multilib git gnupg gperf imagemagick \
  lib32ncurses5-dev lib32readline-dev lib32z1-dev libelf-dev liblz4-tool \
  libncurses5 libncurses5-dev libsdl1.2-dev libssl-dev libxml2 \
  libxml2-utils lzop pngcrush rsync schedtool squashfs-tools xsltproc zip zlib1g-dev
# 3. 拉 lean-droid，同步，打补丁，编译（见 docs/BUILD.md）
git clone https://github.com/kx6915/lean-droid.git
cd lean-droid && ./scripts/sync.sh ~/lean-droid-src
./scripts/apply-patches.sh ~/lean-droid-src
./scripts/build.sh ~/lean-droid-src
# 4. 编完立刻把镜像传回（scp / s3），然后停机（stop，不是 terminate，
#    保留磁盘以便重编），再核对账单
```

**铁律：编完就停机。按量计费不停机，一天 $16.32，一个月 $496.40。**

## 7. 风险

- 首次编译失败是大概率事件：AdServices 补丁缺口（见 docs/BUILD.md）、设备树未定（Pixel / RK3588 二选一未定）、vendor blobs 缺失，都可能导致编译失败，一次 $10–20 就没了。
- Spot 实例便宜但会被中断，同步和编译都要能断点续跑，不要在 Spot 上跑不可中断的步骤。
- 体验金归属未核实（见第 4 节），不要假设免费。
- 区域限制策略未核实，不要假设 us-east-1 能开。
- 2027-10-18 有定时任务停全部 AWS 机器，长期编译机不要跨过这个时间点。

## 8. 结论（给主 agent / 用户决定）

- 最便宜的真编译路线：c6i.4xlarge 按量，24 小时含调试约 **$19**，3 次尝试约 **$57**。
- 如果体验金能抵 Index Zero 的 EC2，成本可忽略；如果不能，每次尝试都是真金白银。
- 在体验金归属、区域、设备树三件事核实之前，不要开机器。
- 在那之前，GSI 改包（见 docs/GSI.md）是零成本的先行路线。
