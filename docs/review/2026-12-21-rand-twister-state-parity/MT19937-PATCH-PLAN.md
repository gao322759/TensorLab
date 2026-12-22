# TL-L2-RAND-TWISTER-PARITY：MT19937 引擎的可切换落地（**已应用 / 默认关闭 / 未整 crate 编译**）

> 状态：**APPLIED（默认 LCG，B 臂 opt-in）/ 沙箱整体 INCONCLUSIVE**。2026-12-21 已把本计划的
> §2/§3/§4 落成实际改动，并在同一棵树上做成**可切换引擎**：
> 不设 `RUNMAT_RNG_ENGINE` ⇒ A 臂（HEAD 的 64-bit LCG，逐位不变）；
> `RUNMAT_RNG_ENGINE=twister` ⇒ B 臂（MATLAB `rng(s,'twister')` 的 MT19937，625 字状态）。
> 落地记录、实跑证据与两臂验收脚本见 §7/§8；补丁登记见 `third_party/runmat/PATCHES.md` P12。
>
> 参考数据：`tests/fixtures/rand_r2026a/`（MATLAB R2026a `26.1.0.3203278`，4 seed × 624 uint32，
> `%.17g` 值 + 十六进制锚）。数据自洽性已双路复核（CSV/JSON/summary 互推 + MT19937 教科书递推）。

## 1. 根因链（逐条实读，行号为当前 vendored 树）

| # | 判定 | 证据位置 | 与 MATLAB R2026a 的差异 |
|---|---|---|---|
| R1 | **没有 MT19937**。全局只有一条 64-bit LCG（PCG 常数），`twister` 只是别名 | `runmat-runtime/src/builtins/common/random.rs:8-11`（`RNG_MULTIPLIER=6364136223846793005`、`RNG_INCREMENT=1`）、`:16-31`（`enum RngAlgorithm { RunMatLcg }`，`as_str() => "twister"`）、`:336-341`（`next_u64_state`） | MATLAB twister 是 32-bit MT19937（624 字 + index），周期 2^19937-1；此处周期 2^64 |
| R2 | **seed 0 不走 5489**。`mix_seed(0)` 直接返回 `DEFAULT_RNG_SEED = 0x9e3779b97f4a7c15`（SplitMix64 常数） | `random.rs:7`、`:136-156`（`mix_seed`） | MATLAB `rng(0)` ⇒ `mt[0] = 5489`（本仓参考数据 seed=0 首字实测 5489） |
| R3 | **无 init_genrand 递推**。seed 只做 SplitMix64 混淆成 1 个 u64 | `random.rs:136-156`、`:169-172`（`set_seed`） | MATLAB：`mt[i] = 1812433253*(mt[i-1]^(mt[i-1]>>30)) + i`，i=1..623（参考数据 4 seed 全部逐字复现该递推，0 处不符） |
| R4 | **状态布局不兼容**。`rng` 返回 `State` 为 `1x2` double（`[lo, hi]`，由 1 个 u64 拆半） | `runmat-runtime/src/builtins/stats/random/rng.rs:421-441`（`snapshot_to_value`：`Tensor::new(vec![lo, hi], vec![1, 2])`）；反解 `:593-641`（`parse_state_scalar` 只接受 1 或 2 个元素） | MATLAB：`625x1 uint32`，元素 1..624 = `mt[0..623]`，元素 625 = index（静止 624）。⇒ MATLAB 的 `rng(s)` 结构体在 RunMat 侧**无法还原**，RunMat 的也喂不回 MATLAB |
| R5 | **rand 取值方式不同**。`(u64 >> 11) * 2^-53`（单 64 位字截 53 位） | `random.rs:330-334`（`next_uniform_state`） | MATLAB：**相邻两个** 32 位 tempered 字 `((a>>5)*2^26 + (b>>6)) * 2^-53`，每个 `rand` 消耗 2 个字。本仓参考数据 4 seed × 前 5 值（20 个 double）全部逐位复现该式 |
| R6 | **GPU 侧状态同步也只认 u64**。`sync_provider_state(state: u64)` → `provider.set_rng_state(u64)` | `rng.rs:736-743`；调用点 `rand.rs:376-377` | 换引擎后 GPU 抽样的种子必须改为 625 字或显式声明「GPU 侧仍不同流」 |

**当前实测行为**（源码转写，非二进制实跑；转写口径 = 上述 4 处代码逐行等价实现，seed=42 首值
`0.6800231656097514` 与 `docs/gaps.md` K57 记录的 TL 实测值**逐位相同**，转写保真度由此交叉确认）：

| seed | RunMat 现行首值 `%.17g` | RunMat hex | MATLAB 首值 | MATLAB hex |
|---|---|---|---|---|
| 0 | 0.097251095525163644 | `3FB8E572A2C7DF38` | 0.81472368639317894 | `3FEA1237688ABA7B` |
| 1 | 0.522676371628915 | `3FE0B9C3CC513861` | 0.417022004702574 | `3FDAB07D0FFA3C06` |
| 42 | 0.6800231656097514 | `3FE5C2BFF11A1EEB` | 0.37454011884736249 | `3FD7F8771E5F51EC` |
| 20261211 | 0.038170047365107429 | `3FA38B06423D6480` | 0.57348462456004323 | `3FE259FC6D67D0AF` |

## 2. 最小改动集（**已落地**，默认关闭；行号为落地后实读）

> 「最小」= 让 4×624 状态与 `rand` 首值逐位一致所需的**最少**接口面；不含分布采样算法本身的改动
> （gamma/binomial 等只改随机源形参类型，算法不动）。

1. **新增 `Mt19937` 引擎**（§3，落地于 `random.rs:44-117`）：624 字 + index，`from_matlab_seed`（seed 0 → 5489）、
   `next_u32`（含 twist + temper）、`next_double`（双字 53 位）、`words()`、`index_field()`、`from_state()`（625 字回灌）。
2. **统一随机源类型**：`random.rs` 里 10 个 `fn ...(state: &mut u64, ...)` 与 26 处 `guard.state` 引用
   （含 2 处赋值）改为 `&mut Engine`（`Engine::Twister(Mt19937)` / `Engine::Lcg(u64)` 两态，后者保留
   `rng(...,'runmat-lcg')` 的别名语义）。
   受影响签名（落地后行号）：`random.rs:451` `generate_integer_offsets_from_state`、`:519` `next_lcg_u64`、
   `:543` `next_normal_pair`、`:722` `sample_gamma_shape_scale`、`:736` `sample_binomial`、`:761`
   `sample_binomial_direct`、`:771` `sample_poisson_knuth`、`:787` `sample_binomial_normal_approx`；
   `advance_state` 更名 `advance_lcg_state`（`:493`）只给 LCG 用，MT 侧走 `Engine::skip_uniforms`（`:180`）顺序推进 `2n` 字。
3. **`RngSnapshot` 携带引擎**：字段名仍叫 `state`，类型 `u64` → `Engine`（`Mt19937` 为 `Copy`，`RngSnapshot: Copy` 保持；
   既有 `assert_eq!(a.state, b.state)` 断言靠 `Engine: PartialEq + Debug` 原样成立）。
   `legacy_seed_value`/`set_legacy_seed`（`random.rs:381-416`）仍以 `u64` 为对外 token，内部改读 `Engine::matches_seed`。
4. **`rng` 状态结构体改为 625 字**（§4 的 diff 形态）：B 臂 `snapshot_to_value` 输出 `625x1` double（`uint32` 全域
   在 f64 中精确可表示），A 臂仍 `1x2`；反解 `parse_state_engine` 按元素数判引擎（1/2 ⇒ Lcg，624/625 ⇒ Twister），
   因此两臂结构体可互喂；`Type` 两臂都返回 `"twister"`。
5. **GPU 同步**：`sync_provider_state(u64)` 签名不变，B 臂取值 `mt[0] as u64 | (mt[1] as u64) << 32`
   （`Engine::provider_word`）；**GPU 侧仍是 LCG 流**，已在源码注释与 PATCHES P12 登记（本轮不扩
   `runmat_accelerate_api` 签名；扩 API 属第二阶段，涉及 `set_rng_state` 跨 crate 契约）。

## 3. 核心算法代码（等价性已用 Python 逐位复核 4×624 + 20 个 double）

> **落地形态以源码为准**：`runmat-runtime/src/builtins/common/random.rs:44-117`（`Mt19937`）与 `:121-219`（`Engine`）。
> 与下面草案的差异：`from_matlab_seed` 形参改为 `u32`（超域由 `Engine::for_new_seed` 显式报错）、
> 新增 `from_state`（625 字回灌）、`next_u32`/`next_double` 为私有、对外只暴露 `Engine::next_uniform`。

```rust
// 落地位置：runmat-runtime/src/builtins/common/random.rs 顶部（未新建文件）
#[derive(Clone, Copy, Debug)]
pub(crate) struct Mt19937 {
    mt: [u32; 624],
    index: usize,
}

impl Mt19937 {
    const N: usize = 624;
    const M: usize = 397;
    const MATRIX_A: u32 = 0x9908_B0DF;
    const UPPER_MASK: u32 = 0x8000_0000;
    const LOWER_MASK: u32 = 0x7FFF_FFFF;

    /// `rng(s,'twister')` / `rng(s)`：MATLAB 把 seed 0 特例成 5489。
    pub(crate) fn from_matlab_seed(seed: u64) -> Self {
        let seed_word = if seed == 0 { 5489u32 } else { seed as u32 };
        let mut mt = [0u32; Self::N];
        mt[0] = seed_word;
        for i in 1..Self::N {
            let prev = mt[i - 1];
            mt[i] = 1_812_433_253u32
                .wrapping_mul(prev ^ (prev >> 30))
                .wrapping_add(i as u32);
        }
        Self { mt, index: Self::N }
    }

    pub(crate) fn words(&self) -> &[u32; Self::N] {
        &self.mt
    }

    /// MATLAB 状态第 625 个元素：静止时为 624。
    pub(crate) fn index_field(&self) -> u32 {
        self.index as u32
    }

    fn twist(&mut self) {
        for k in 0..Self::N {
            let y = (self.mt[k] & Self::UPPER_MASK) | (self.mt[(k + 1) % Self::N] & Self::LOWER_MASK);
            let mut next = self.mt[(k + Self::M) % Self::N] ^ (y >> 1);
            if y & 1 == 1 {
                next ^= Self::MATRIX_A;
            }
            self.mt[k] = next;
        }
        self.index = 0;
    }

    pub(crate) fn next_u32(&mut self) -> u32 {
        if self.index >= Self::N {
            self.twist();
        }
        let mut y = self.mt[self.index];
        self.index += 1;
        y ^= y >> 11;
        y ^= (y << 7) & 0x9D2C_5680;
        y ^= (y << 15) & 0xEFC6_0000;
        y ^= y >> 18;
        y
    }

    /// MATLAB `rand`：相邻两个 tempered 32 位字拼 53 位，**顺序不可交换**。
    pub(crate) fn next_double(&mut self) -> f64 {
        let a = self.next_u32();
        let b = self.next_u32();
        (((a >> 5) as f64) * 67_108_864.0 + ((b >> 6) as f64)) * (1.0 / 9_007_199_254_740_992.0)
    }
}
```

## 4. `rng` 状态结构体（625 字）的改动形态

```diff
--- a/runmat-runtime/src/builtins/stats/random/rng.rs
+++ b/runmat-runtime/src/builtins/stats/random/rng.rs
@@
-    let lo = (snapshot.state & 0xFFFF_FFFF) as f64;
-    let hi = (snapshot.state >> 32) as f64;
-    let tensor = Tensor::new(vec![lo, hi], vec![1, 2])
+    // MATLAB R2026a：625x1 uint32，元素 1..624 = mt[0..623]，元素 625 = index（静止 624）。
+    let mut words: Vec<f64> = snapshot
+        .mt
+        .words()
+        .iter()
+        .map(|word| f64::from(*word))
+        .collect();
+    words.push(f64::from(snapshot.mt.index_field()));
+    let tensor = Tensor::new(words, vec![625, 1])
         .map_err(|e| rng_internal_error(format!("rng: {e}")))?;
```

反解侧（`parse_state_scalar`）需接受 624/625 元素并写回 `mt` 与 `index`；`Tensor` 用 double 承载 uint32 全域
（`u32::MAX = 4294967295 < 2^53`，精确）。

> **落地形态**：`rng.rs:423-455`（`snapshot_to_value` 用 `match snapshot.state` 分双布局，A 臂仍 `1x2`）与
> `rng.rs:511-561`（`parse_state_engine` 按元素数判引擎 + `parse_twister_state` 逐字校验并还原 index）。

## 5. 验证边界（本轮 **INCONCLUSIVE** 的项，逐条说明为什么）

1. **沙箱无法编译宿主 crate**：`cc`/`gcc`/`clang`/`ld` 全缺，且 `/usr/lib/x86_64-linux-gnu/crt1.o` 不存在
   ⇒ `cargo check -p runmat-runtime --offline --lib` 实测
   `error: linker "cc" not found`（`quote`/`proc-macro2`/`libc`/`serde_core` 的 build script 都无法链接）。
   因此 **`rng.rs` / `rand.rs` 的集成编译与 `cargo test` 未执行**；只能靠 §7 的等价壳与 Windows 两臂脚本补证。
2. **默认流不切换**：本轮默认仍是 LCG，故 `tests/toolbox_cases/*.json` 的数值基线**不需要**重采，
   `docs/gaps.md` K57 的 `rng(42)` 首值等既有实测数字**不受影响**。是否把 MT19937 设为默认是另一个决策
   （改默认流 = 改尺子，须升版本 + 重采基线 + 全量对拍）。
3. **无 MATLAB**：B 臂的参照只来自用户 2026-12-21 采集的 4×624 fixture；MATLAB 现场复采仍需 Windows。

## 6. 在 Windows（有 Rust 的机器）上的两臂验收（复用已有二进制）

补丁按「引擎 / 测试」拆成两个，避免测试模块的上下文拖累引擎补丁（用户 HEAD `466f6be` 没有该模块）：

| 补丁 | 内容 | 适用 |
|---|---|---|
| `mt19937-engine.patch` | 只有 `random.rs` / `rng.rs` / `rand.rs` 的引擎改动，**不含** `twister_state_parity` 测试模块 | 必打 |
| `mt19937-canary-tests.patch` | 只有 `rng.rs` 末尾的 `twister_state_parity` 测试模块（doc + 4 个测试） | 可选（C1/C3 需要） |

两臂都不再新建 target、不再新建 worktree、脚本内**不做**任何 apply/revert，也**不再调用 `cargo test`**：
- **A 臂** = 改动前的冻结 exe，默认 `target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe`
  （HEAD `466f6be` 的 pre-change 构建），可用 `-AArmExe <path>` 覆盖；文件不存在直接 `exit 2` 并打印应放的路径。
- **B 臂** = 当前树（用户已打引擎补丁）。脚本在**主 `target`** 目录里跑增量 `cargo build -p tl-cli`，
  复用已编好的 HDF5，产物 `target\debug\tensorlab.exe`，运行时设 `RUNMAT_RNG_ENGINE=twister`。
- 脚本检查 `CARGO_TARGET_DIR`：指向仓库外的新目录会强制全量重编，直接 `exit 2` 并提示取消该变量。

判据全部来自**真二进制 probe**（`runmat-runtime` 的测试目标在本机缺 dev-deps，见 §7 工程债）：
- **C2**：A 臂（清空 env）与 B 臂（清空 env）各跑一次首值 probe，两者必须逐位相同且等于 §1 的 LCG 表；
- **C1+C3（合并）**：B 臂（env=twister）用 `rng(seed,'twister'); s=rng;` 打印 625 字 State，
  前 624 字与 `tests/fixtures/rand_r2026a/rand_states_4x624_20261221-192345.csv` **逐字**比较，
  第 625 字（index 字段）必须为 624；A 臂不参与状态比较；
- **C4**：B 臂（env=twister）`state` 形状必须 `625x1`、4 个 seed 首值等于 MATLAB 表，且与 A 臂不同。

> **入口以 `two_arm_accept_probe.ps1` 为准**（首行会打印 `PROBE_SCRIPT_VERSION=probe-only-2026-12-22`，用于识别旧副本）；
> 同名旧文件 `two_arm_accept.ps1` 保留不动，仅作对照。

操作顺序：

```powershell
# 0) 仓库根目录，把引擎改动打到当前树（干净工作区，不提交）
git apply docs/review/2026-12-21-rand-twister-state-parity/mt19937-engine.patch

# 0b) 可选：再打测试模块，C1/C3 才会真正执行（不打则自动 SKIP）
git apply docs/review/2026-12-21-rand-twister-state-parity/mt19937-canary-tests.patch

# 1) 跑两臂（A 臂 = 冻结 exe，B 臂 = 当前树增量构建）
powershell -NoProfile -ExecutionPolicy Bypass -File docs\review\2026-12-21-rand-twister-state-parity\two_arm_accept_probe.ps1

# 2) 收工：撤掉两个补丁（脚本只读用户树，不替你还原）
git apply -R docs/review/2026-12-21-rand-twister-state-parity/mt19937-canary-tests.patch
git apply -R docs/review/2026-12-21-rand-twister-state-parity/mt19937-engine.patch
```

**若 B 臂增量构建仍触发 HDF5 重编**（日志里再次出现 `hdf5-metno-src` 且 CMake 报
`Visual Studio 18 2026` 未知 generator），回退到 Ninja 生成器，仍在原 `target` 里增量：

```powershell
$env:CMAKE_GENERATOR = "Ninja"     # CMake 会复用已有 build tree，不重下依赖
cargo build -p tl-cli
# 若 PATH 里没有 ninja：$env:CMAKE_MAKE_PROGRAM = "C:\path\to\ninja.exe"
```

> 5.1 的坑已在脚本内处理：`$ErrorActionPreference='Continue'` + `2>&1 | ForEach-Object { "$_" }`，
> 只用 `$LASTEXITCODE` 判成败，不会再把 cargo 的 `Compiling...` 当 `NativeCommandError` 中断。
> 状态 dump 失败时脚本会打印定位提示（block 数为 0 / word 非纯数字 / width 非 625x1 / 字数少于 `state.len`）。

等价的手工最小命令：

```powershell
# C1 纯算法对照（常开，两臂都必须绿；不依赖 env、不碰全局 RNG）
cargo test -p runmat-runtime --lib mt19937_engine_matches_matlab_reference_state -- --nocapture
cargo test -p runmat-runtime --lib skip_uniforms_matches_sequential_draws_for_both_engines

# C2 A 臂（反向打回补丁后的 HEAD）默认流不变：不设 env，重跑既有随机单测
cargo test -p runmat-runtime --lib stats::random
cargo test -p runmat-runtime --lib random

# C3 B 臂宿主对照（4 个 seed 必须 624/624 + index=624 + 首值位型相等）
$env:RUNMAT_RNG_ENGINE = "twister"
cargo test -p runmat-runtime --lib rand_host_stream_matches_matlab_r2026a_twister -- --ignored --nocapture
Remove-Item Env:\RUNMAT_RNG_ENGINE

# C4 B 臂 625 字状态布局 + rng(s) 往返（走真二进制更直观）
cargo run -p tl-cli -- run <probe>.m
```

参考数据可用 `RUNMAT_RAND_REF_DIR` 指到任意目录（默认解析到仓内 `tests/fixtures/rand_r2026a`）。

## 7. 落地记录（2026-12-21）

**改动面**（`git diff --stat`）：`runmat-runtime/src/builtins/common/random.rs` +339/−79、
`.../stats/random/rng.rs` +188/−?、`.../array/creation/rand.rs` +6/−2（详见本目录 `mt19937-engine.patch`）。

| 项 | 落地形态 |
|---|---|
| 引擎 | `enum Engine { Lcg(u64), Twister(Mt19937) }`，`Mt19937 { mt: [u32;624], index: usize }`（`Copy + Debug + PartialEq + Eq`） |
| 开关 | `RUNMAT_RNG_ENGINE`：未设/其它 ⇒ LCG；`twister`/`mt19937` ⇒ MT。**只在 `set_seed`/`set_default`/`reset_rng` 读取**，不缓存 |
| seed | B 臂 `seed 0 → 5489` + `init_genrand`；`seed ≥ 2^32` 显式报错（不静默截断）；A 臂仍 `mix_seed` 全域 u64 |
| rand | B 臂 `((a>>5)*2^26 + (b>>6))*2^-53`（每次 2 个 32 位字）；A 臂 `(u64>>11)*2^-53` |
| 跳步 | `Engine::skip_uniforms`：LCG 用 `advance_lcg_state`（O(log n)），MT 顺序推进 `2n` 字 |
| rng 状态 | A 臂 `1x2`；B 臂 `625x1`（前 624 字 + index）。反解按元素数判引擎，两臂结构体可互喂 |
| GPU | `provider_word()` 保持 u64 契约；B 臂 = `mt[0]｜mt[1]<<32`；GPU 侧仍是 LCG 流（已登记） |

**沙箱内已实跑的证据**（不能替代 Windows 的 crate 级 `cargo test`）：

1. `rustfmt --edition 2021 --check` 三个改动文件 CLEAN。
2. 用最小 crate 壳 `include!` **整个 `random.rs`**（仅桩 `RuntimeError`/`BuiltinResult`/`build_runtime_error`/
   `common::test_support`），`x86_64-unknown-linux-musl` 编译通过；`--test` 构建实跑
   `integer_offset_tests` **3/3 绿**（A 臂与 `RUNMAT_RNG_ENGINE=twister` 各跑一次）。
3. 逐字抽出引擎段编成独立二进制实跑：
   - B 臂 4/4 seed `words_match=true`、`index_field=624`、首值位型 `3FEA1237688ABA7B` / `3FDAB07D0FFA3C06` /
     `3FD7F8771E5F51EC` / `3FE259FC6D67D0AF`、`index_after_rand=2`、625 字回灌 `roundtrip=true`；
   - A 臂 4 个首值位型 `3FB8E572A2C7DF38` / `3FE0B9C3CC513861` / `3FE5C2BFF11A1EEB` / `3FA38B06423D6480`
     与 §1 表**逐位相同**（= 默认流未变）；
   - `skip_uniforms` 与逐次抽取等价、`matches_seed` 锚 PASS。

**已知 B 臂偏差（不改断言，如实登记）**：① GPU/`gpuArray` 抽样仍走 LCG；② `seed ≥ 2^32` 在 B 臂报错，
故 `rng_wide_seed_is_gated_and_query_preserves_exact_seed` 在 B 臂红；③ `rng_syncs_provider_state` 依赖
GPU 与 CPU 同流，在 B 臂红。这两条是**能力边界**而非回归，A 臂（默认）全绿。

**工程债（本轮不修，仅登记）**：`runmat-runtime` 的**测试目标**在本机不可编译——`cargo test -p runmat-runtime --lib`
报 324 errors，反复缺 dev-deps `runmat_accelerate` / `tempfile` / `axum` / `matfile` / `wgpu`；而普通
`cargo build -p tl-cli` 与真二进制 probe 都正常（C4 实测绿）。故两臂验收改为「probe + 4×624 fixture 对拍」，
脚本里已无 `cargo test`。修 dev-deps 需改 vendored 测试目标，超出本补丁范围，另立任务。
（日志：`System.Man....txt`，用户 2026-12-22 上传。）

### 7.1 两臂验收结果（2026-12-22，用户 Windows 实跑，**ALL CHECKS PASS**）

| 项 | 结果 |
|---|---|
| 入口 | `two_arm_accept_probe.ps1`（首行 `PROBE_SCRIPT_VERSION=probe-only-2026-12-22`），纯 probe、无 `cargo test` |
| A 臂 | 冻结 exe `target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe`（HEAD `466f6be` 的 pre-change 构建）；不参与状态比较 |
| B 臂 | 当前树 + engine-only 补丁，主 `target` 目录增量 `cargo build -p tl-cli`（复用已编 HDF5）→ `target\debug\tensorlab.exe`，`RUNMAT_RNG_ENGINE=twister` |
| C1+C3（合并） | 状态级：4 seed × 624 字 = **2496/2496 字逐字一致**，4/4 seed 的 index 字段（第 625 元素）= **624**；宽度 `625x1` |
| C2 | A 臂默认流与 B 臂（env 清空）默认流**逐位相同**，且等于 §1 的 LCG 表：`3FB8E572A2C7DF38` / `3FE0B9C3CC513861` / `3FE5C2BFF11A1EEB` / `3FA38B06423D6480`（seed 0/1/42/20261211） |
| C4 | 4 seed 首值**位级一致**：`0.81472368639317894`(`3FEA1237688ABA7B`) / `0.417022004702574`(`3FDAB07D0FFA3C06`) / `0.37454011884736249`(`3FD7F8771E5F51EC`) / `0.57348462456004323`(`3FE259FC6D67D0AF`)；`state 625x1`；A/B 两臂值互不相同 |
| fixture | `rand_states_4x624_20261221-192345.csv` sha256 `49a815e00d00feac0bcb11572e7567e9a00d0079d808d43cd1152ab2f94849db`（2496 行）；`.json` `d473e31b1ed1e0143fcab7c08598ef9cdbf6cad0bdd36809fba58f9c378e4de7`；`summary.txt` `642b5ddea51b6c72b93f8b619b9866b25b490838f0ab225fa24b944180a3473f` |
| 默认流 | **未改**：不设 `RUNMAT_RNG_ENGINE` 时仍是 HEAD 的 64-bit LCG；是否切默认由用户决定（改默认 = 升版本 + 重采 toolbox 基线） |

截图/日志之外的判定依据全部在脚本输出中（PASS/FAIL 逐行 + 失败时 `dumped[i]` / `fixture[i]` 并排 diff）。

### 7.2 默认流切换：MT19937 成为默认（2026-12-22，用户批准）

**变更点**
1. `twister_enabled()` 反转为「默认 MT」：未设 / 其它值 ⇒ `Engine::Twister`；只有 `RUNMAT_RNG_ENGINE=lcg|runmat-lcg`
   才回退 LCG。`rng(seed)`、`rng('default')`、`rng(seed,'twister')`、`rng('shuffle')`（时间种子 → `set_seed`）全部走 MT。
2. `rng` 查询默认 `state = 625x1`（`Type` 仍 `"twister"`）；`rng(s)` 按元素数恢复：624/625 ⇒ MT，1/2 ⇒ 旧 LCG 状态（兼容旧存档）。
3. `rand('state',s)` / `rand('seed',s)` 保持旧接口：setter 走默认流（现为 MT），`rand('state')` 仍返回可回灌的 u64 token，旧 token 仍能还原原引擎。
4. GPU/`gpuArray` 抽样**不改**：`provider_word()` 仍发 u64、GPU 侧仍是 LCG，与 CPU MT 不同流（MATLAB GPU 也与 CPU 不同流）。

**补丁与 apply 顺序**（对 `466f6be` 基线）

| 顺序 | 补丁 | 说明 |
|---|---|---|
| 1 | `mt19937-cumulative.patch` | 一次性含引擎 + 默认切换；直接打在 `466f6be` |
| 或 1 | `mt19937-engine.patch` → 2 | `mt19937-default-stream.patch` | 分两步：先引擎（默认仍 LCG），再切默认 |

**预期会变值的用例：51 条**（来自 `RAND-DEFAULT-STREAM-CENSUS.md` §2.2，全部在 `tests/toolbox_cases/`）

| 分类/函数 | 行数 | 门禁 | 换流后 |
|---|---|---|---|
| `image` / `imnoise` | 13 | `matlab:false`、`compare=[]`（只验不报错） | **5 行变值**（normal[0..2]、boundary[1..2]）；2 行消耗流但值不变；1 行抽 0 次；5 行前置校验即报错 |
| `sparfun` / `sprandn` | 7 | `matlab:true`，`compare=['y']`=size/nnz | 值变，**比较量不变** |
| `sparfun` / `sprandsym` | 7 | `matlab:true`，`compare=['y']`=size/nnz/max|D| | 值变，比较量不变 |
| `optimization` / `ga` | 8 | `matlab:false`（SKIP） | 变值，无门禁 |
| `optimization` / `particleswarm` | 8 | `matlab:false`（SKIP） | 变值，无门禁 |
| `optimization` / `simulannealbnd` | 8 | `matlab:false`（SKIP） | 变值，无门禁 |
| 其余 31 个函数条目 | 3197 | — | 不变 |

> **51 条不改**（本轮不动 `tests/toolbox_cases/*.json`、不放宽容差）：由工具箱对标负责人在对拍结果出来后处理。
> 真会翻红的只有 `crates/tl-commands/tests/adversarial.rs:242-265`（`rng(11)`/`rng(12)` 的 GA/SA/PSO 落点，tol=0.05）——**不得放宽**，
> 先单跑，翻红先排 K13，再按 A/B 决策报用户。

**3 处旧数字（文本义务，不等于门禁）**

| # | 位置 | 现状 | 换流后 |
|---|---|---|---|
| R1 | `tests/toolbox_cases/optimization.json:145`（particleswarm-boundary-4 note） | `1.0001473359653925` / `2.1707886698144191e-08`（旧 LCG 实测） | 失效，需重跑更新或标注「R12 前」；`matlab:false` 不涉门禁 |
| R2 | `tests/toolbox_cases/optimization.json:187`（simulannealbnd-abnormal-7 note） | 同上 | 判定与流无关（K57），note 需复核 |
| R3 | `docs/gaps.md:157`（K57） | `rng(42)` 首值 TL `0.6800231656097514` | 应改为 MATLAB 的 `0.37454011884736249` |

**回滚**
- 代码级：`git apply -R mt19937-default-stream.patch`（回到「默认 LCG」，引擎仍在）；或整个 `git apply -R mt19937-cumulative.patch`。
- 运行级（不改代码）：设 `RUNMAT_RNG_ENGINE=lcg` 即恢复旧流（`rng` 的 `Type` 仍是 `"twister"`，state 回 1x2）。
- 双跑对比：`RUNMAT_RNG_ENGINE=lcg` 与不设各跑一次 `toolbox_compare`，逐类 diff。

## 8. 覆盖包与 Diff

| 文件 | 用途 |
|---|---|
| `mt19937-engine.patch` | **仅引擎**：`random.rs`/`rng.rs`/`rand.rs` 的 diff，已剔除 `twister_state_parity` 模块；在「无 canary 模块的干净基线」上 `git apply --check` 通过（27,570 B，31 hunks） |
| `mt19937-canary-tests.patch` | **仅测试**：`rng.rs` 末尾模块（doc + 4 个测试），叠在引擎补丁之后打（17,461 B） |
| `two_arm_accept_probe.ps1` | Windows 两臂验收（**纯 probe，不用 `cargo test`**）：A 臂复用冻结 exe（`-AArmExe` 可覆盖）、B 臂在主 `target` 增量构建并设 `RUNMAT_RNG_ENGINE=twister`；C1+C3 改为 4×624 状态逐字对拍 fixture，C2 为 A/B 默认流逐位一致，C4 为 625x1 + MATLAB 首值；无 worktree/apply；**纯 ASCII / 无 BOM / CRLF / 无 PS7-only 语法** |
| `RAND-DEFAULT-STREAM-CENSUS.md` | 隐式随机依赖清单与影响分级（上一轮产出） |
