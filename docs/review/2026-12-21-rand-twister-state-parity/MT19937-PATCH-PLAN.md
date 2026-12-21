# TL-L2-RAND-TWISTER-PARITY：MT19937 状态对齐的最小 patch 计划（DRAFT，**未应用、未编译**）

> 状态：**DRAFT / NOT APPLIED / NOT COMPILED**。本文件只给根因、改动清单、核心算法代码与验收命令；
> 未写入 `third_party/runmat` 的任何引擎代码（沙箱无 `cc`/`crt1.o`，无法编译验证，见 §5）。
> 唯一已入库的改动是**测试**（`runmat-runtime/src/builtins/stats/random/rng.rs` 末尾
> `#[cfg(test)] mod twister_state_parity`），已在 `third_party/runmat/PATCHES.md` P12 登记。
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

## 2. 最小改动集（按依赖顺序；**未落地**）

> 「最小」= 让 4×624 状态与 `rand` 首值逐位一致所需的**最少**接口面；不含分布采样算法本身的改动
> （gamma/binomial 等只改随机源形参类型，算法不动）。

1. **新增 `Mt19937` 引擎**（§3，新代码，~70 行）：624 字 + index，`from_matlab_seed`（seed 0 → 5489）、
   `next_u32`（含 twist + temper）、`next_double`（双字 53 位）、`words()`、`index_field()`。
2. **统一随机源类型**：`random.rs` 里 10 个 `fn ...(state: &mut u64, ...)` 与 26 处 `guard.state` 引用
   （含 2 处赋值）改为 `&mut Engine`（`Engine::Twister(Mt19937)` / `Engine::Lcg(u64)` 两态，后者保留
   `rng(...,'runmat-lcg')`）。
   受影响签名（实读行号）：`random.rs:250` `generate_integer_offsets_from_state`、`:297` `advance_state`、
   `:330` `next_uniform_state`、`:336` `next_u64_state`、`:343` `next_normal_pair`、`:514`
   `sample_gamma_shape_scale`、`:537` `sample_binomial`、`:562` `sample_binomial_direct`、`:572`
   `sample_poisson_knuth`、`:588` `sample_binomial_normal_approx`；`advance_state` 的 LCG 跳步公式对 MT 不成立，
   MT 侧改为 `skip(n)` 顺序调用（或保留跳步仅给 LCG 用）。
3. **`RngSnapshot` 携带引擎**：`state: u64` → `engine: Engine`（`Mt19937` 为 `Copy`，`RngSnapshot: Copy` 可保）。
   `legacy_seed_value`/`set_legacy_seed`（`random.rs:174-196`）仍以 `u64` 为对外 token，内部改读引擎。
4. **`rng` 状态结构体改为 625 字**（§4 的 diff 形态）：`snapshot_to_value` 输出 `625x1` double（`uint32` 全域
   在 f64 中精确可表示）；`parse_state_scalar` 接受 624/625 元素并还原 index；`Type` 仍返回 `"twister"`。
5. **GPU 同步**：`sync_provider_state(u64)` 保持签名不变，取值改为 `mt[0] as u64 | (mt[1] as u64) << 32`
   **并在 `docs/kernel-notes.md` 显式登记「GPU 侧与 CPU MT 不同流」**（本轮不扩 `runmat_accelerate_api`
   签名；扩 API 属第二阶段，涉及 `set_rng_state` 跨 crate 契约）。

## 3. 核心算法代码（等价性已用 Python 逐位复核 4×624 + 20 个 double）

```rust
// 拟新增 runmat-runtime/src/builtins/common/mt19937.rs（或并入 random.rs 顶部）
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

## 5. 为什么本轮不落地（BLOCKED 项）

1. **沙箱无法编译宿主 crate**：`cc`/`gcc`/`clang`/`ld` 全缺，且 `/usr/lib/x86_64-linux-gnu/crt1.o` 不存在
   ⇒ `cargo check -p runmat-runtime --offline --lib` 实测
   `error: linker "cc" not found`，连 `proc-macro2`/`libc` 的 build script 都链接不了。
   （**已取得的旁证**：canary 的「参考侧」函数已原样抽出、以 `x86_64-unknown-linux-musl` 自包含链接
   编成独立二进制实跑通过，4/4 seed 全绿；`serde_json` 段与宿主侧断言段仍未编译，须 Windows 执行。）
2. **换默认流是「改尺子」级变更**：`random.rs:7` 的固定默认种子决定了所有不写 `rng(` 的用例的流；
   `docs/review/2026-12-11-l2-rand-twister-parity/RAND-GENERATOR-MITIGATION-PLAN.md` §4 的
   「隐式随机依赖清单 + 两臂对拍」**尚未产出**，此时落地无法判定 `tests/toolbox_cases/*.json` 里哪些
   数值断言该动、哪些不该动。
3. **无 MATLAB**：改完必须重采参照（`tests/toolbox_compare.mjs` 的对拍基线），沙箱内做不到。

## 6. 在 Windows（有 Rust + MATLAB 的机器）上的最小验收命令

```powershell
# 0) 只跑参考数据自洽性（当前实现下也应为绿；验证 fixture 与 MT19937 定义）
cargo test -p runmat-runtime --lib twister_state_parity::rand_reference_files_decode_to_mt19937_state -- --nocapture

# 1) 跑宿主对照（当前必然红：会打印 4 个 seed 的 state 宽度 / 命中字数 / 首值位型）
cargo test -p runmat-runtime --lib twister_state_parity::rand_host_stream_matches_matlab_r2026a_twister -- --ignored --nocapture

# 2) 引擎落地后：把该测试的 #[ignore] 去掉，4 个 seed 必须 624/624 + index=624 + 首值位型相等
#    然后先小面回归，不跑全量：
cargo test -p runmat-runtime --lib stats::random
cargo test -p runmat-runtime --lib random
```

参考数据可用 `RUNMAT_RAND_REF_DIR` 指到任意目录（默认解析到仓内 `tests/fixtures/rand_r2026a`）。
