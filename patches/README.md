# Patches

每个补丁都针对一个已拉到本地核实过的上游文件，不凭记忆写行号。

## 已有的补丁

### 0001-lean-freeze-first-memory-policy.patch

- **目标文件**：`frameworks/base/services/core/java/com/android/server/am/CachedAppOptimizer.java`
- **上游**：LineageOS 21（`lineage-21.0`），AOSP `android-14.0.0_r67`
- **本地核实副本**：`/tmp/lean-upstream/CachedAppOptimizer.java`（2679 行）
- **行号依据**（用 `grep -n` 在该副本上核实）：
  - `DEFAULT_FREEZER_DEBOUNCE_TIMEOUT = 10_000L` 在第 277 行
  - `updateUseFreezer()` 在第 1136 行（`@GuardedBy` 在 1136 行，方法体 1137–1175 行）
  - 上游逻辑：`configOverride == "disabled"` 则关；否则按 `DeviceConfig.NAMESPACE_ACTIVITY_MANAGER_NATIVE_BOOT` 的 `KEY_USE_FREEZER`（默认 `DEFAULT_USE_FREEZER = true`）决定，见第 1140–1151 行
- **改动**：
  1. `DEFAULT_FREEZER_DEBOUNCE_TIMEOUT`：`10_000L` → `2_000L`，后台应用 2 秒即冻结，而不是 10 秒。
  2. `updateUseFreezer()`：只认 `Settings.Global.CACHED_APPS_FREEZER_ENABLED == "disabled"` 这一条显式关闭；`DeviceConfig` 的 `use_freezer=false`（或缺失）不再能关掉 freezer，只要 `isFreezerSupported()` 为真就强制开启。
- **不改的**：`DEFAULT_USE_FREEZER`、`DEFAULT_FREEZER_BINDER_ENABLED`、`isFreezerSupported()` 本身、`updateFreezerDebounceTimeout()` 的回退逻辑均不动。`DeviceConfig` 的 import 仍被文件内其他处使用，不会产生 unused import。
- **设计依据**：`docs/MEMORY-POLICY.md`（先冻结、再压缩、最后才杀）。

## 验证方法（已跑过，见下）

```sh
rm -rf /tmp/test-apply
mkdir -p /tmp/test-apply/services/core/java/com/android/server/am
cp /tmp/lean-upstream/CachedAppOptimizer.java \
   /tmp/test-apply/services/core/java/com/android/server/am/CachedAppOptimizer.java
cd /tmp/test-apply && git init -q .
git apply --check ~/workspace/lean-droid/patches/frameworks-base/0001-lean-freeze-first-memory-policy.patch
git apply ~/workspace/lean-droid/patches/frameworks-base/0001-lean-freeze-first-memory-policy.patch
grep -n "DEFAULT_FREEZER_DEBOUNCE_TIMEOUT = " \
   services/core/java/com/android/server/am/CachedAppOptimizer.java
# 应输出 2_000L
diff services/core/java/com/android/server/am/CachedAppOptimizer.java \
   /tmp/patchgen/CachedAppOptimizer.java   # 应无差异（生成时对照用）
```

**验证结果（2026-12-08，本机实测）**：

- `git apply --check`：通过（`CHECK PASSED`）
- `git apply`：通过（`APPLY PASSED`）
- 应用后第 278 行：`DEFAULT_FREEZER_DEBOUNCE_TIMEOUT = 2_000L`
- 应用后文件与生成补丁时的目标文件逐字节一致

## 未做的验证（诚实说明）

- 没有做全量 `repo sync` 和编译：本机磁盘可用 138G、可用内存约 423M（`free -m` 实测），完整 AOSP 同步约 150–200G、编译需 16G+ 内存，在本机不可行。见 `docs/BUILD.md`。
- 没有刷机验证：补丁只在上游文件副本上验证了能打上，没有在真机上验证 freezer 行为。

## 待办补丁（TODO，未写）

- `build/make`：从 `target/product/base_system.mk` 的 `PRODUCT_PACKAGES` 里去掉 `com.android.adservices`（该文件第 52 行，见 `/tmp/lean-upstream/base_system.mk`，515 行）。不做这一步，光在 manifest 里 `<remove-project>` AdServices 会导致编译时找不到该 APEX 而失败。写补丁时必须先在本地核实 `base_system.mk` 的准确行号再动手。

## 打补丁

```sh
./scripts/apply-patches.sh   # 从 lean-droid 仓根目录运行，见脚本内说明
```

补丁按文件名顺序打，任何一个失败即停，不要跳过继续。
