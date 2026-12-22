use std::collections::{HashMap, VecDeque};
use std::f64::consts::PI;
use std::sync::{Mutex, OnceLock};

use crate::{build_runtime_error, BuiltinResult, RuntimeError};

pub(crate) const DEFAULT_RNG_SEED: u64 = 0x9e3779b97f4a7c15;
pub(crate) const DEFAULT_USER_SEED: u64 = 0;
const RNG_MULTIPLIER: u64 = 6364136223846793005;
const RNG_INCREMENT: u64 = 1;
const RNG_SHIFT: u32 = 11;
const RNG_SCALE: f64 = 1.0 / ((1u64 << 53) as f64);
const MIN_UNIFORM: f64 = f64::MIN_POSITIVE;

/// 随机引擎的开关（`TL-L2-RAND-TWISTER-PARITY`）。
///
/// - 未设置 / 其它值 ⇒ `Engine::Twister`（**默认**，MATLAB `rng(s,'twister')` 的 MT19937）；
/// - `lcg` / `runmat-lcg` ⇒ `Engine::Lcg`（显式回退到 v0.3 的 64-bit LCG）。
///
/// 只在构造/重置随机源（`set_seed` / `set_default` / `reset_rng`）时读取，不缓存，
/// 因此同一进程内改环境变量只影响下一次 reset，不改变已抽取的流。
pub(crate) const RNG_ENGINE_ENV: &str = "RUNMAT_RNG_ENGINE";

fn random_error(label: &str, message: impl Into<String>) -> RuntimeError {
    build_runtime_error(message).with_builtin(label).build()
}

/// 是否走 MT19937（默认）。只有显式 `RUNMAT_RNG_ENGINE=lcg|runmat-lcg` 才回退 LCG。
fn twister_enabled() -> bool {
    match std::env::var(RNG_ENGINE_ENV) {
        Ok(value) => {
            let value = value.trim();
            !(value.eq_ignore_ascii_case("lcg") || value.eq_ignore_ascii_case("runmat-lcg"))
        }
        Err(_) => true,
    }
}

/// MATLAB `twister` 的 MT19937：624 个 32 位字 + 抽取下标。
///
/// 状态布局与 MATLAB `rng(s,'twister')` 一致：`mt[0..623]` 为 624 字（静止时是
/// `init_genrand` 的原始输出，尚未 twist），`index` 为第 625 字（静止 624）。
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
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

    /// `rng(s,'twister')` 的初始化：MATLAB 把 seed 0 特例成 5489，然后走教科书
    /// `init_genrand` 递推 `mt[i] = 1812433253*(mt[i-1]^(mt[i-1]>>30)) + i`。
    pub(crate) fn from_matlab_seed(seed: u32) -> Self {
        let seed_word = if seed == 0 { 5489 } else { seed };
        let mut mt = [0u32; Self::N];
        mt[0] = seed_word;
        for index in 1..Self::N {
            let previous = mt[index - 1];
            mt[index] = 1_812_433_253u32
                .wrapping_mul(previous ^ (previous >> 30))
                .wrapping_add(index as u32);
        }
        Self { mt, index: Self::N }
    }

    /// 从 `rng` 状态结构体（625 字）还原：`words` = 前 624 字，`index` = 第 625 字。
    pub(crate) fn from_state(words: [u32; Self::N], index: usize) -> Option<Self> {
        (index <= Self::N).then_some(Self { mt: words, index })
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
            let y =
                (self.mt[k] & Self::UPPER_MASK) | (self.mt[(k + 1) % Self::N] & Self::LOWER_MASK);
            let mut next = self.mt[(k + Self::M) % Self::N] ^ (y >> 1);
            if y & 1 == 1 {
                next ^= Self::MATRIX_A;
            }
            self.mt[k] = next;
        }
        self.index = 0;
    }

    fn next_u32(&mut self) -> u32 {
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
    fn next_double(&mut self) -> f64 {
        let a = self.next_u32();
        let b = self.next_u32();
        (((a >> 5) as f64) * 67_108_864.0 + ((b >> 6) as f64)) * (1.0 / 9_007_199_254_740_992.0)
    }
}

/// 全局随机源的两态实现：A 臂 `Lcg`（默认，行为与 HEAD 逐位一致）与 B 臂 `Twister`。
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Engine {
    Lcg(u64),
    Twister(Mt19937),
}

impl Engine {
    /// 按 `RUNMAT_RNG_ENGINE` 为给定 seed 构造引擎。
    ///
    /// 默认 MT19937；MT19937 的 seed 域是 `0..2^32`（MATLAB 语义），超域显式报错，
    /// 绝不静默截断成不同流。显式回退 `RUNMAT_RNG_ENGINE=lcg` 时保持旧 `mix_seed`
    /// 的全域 `u64` 行为。
    fn for_new_seed(seed: u64) -> BuiltinResult<Self> {
        if twister_enabled() {
            let word = u32::try_from(seed).map_err(|_| {
                random_error(
                    "rng",
                    format!("rng: seed {seed} exceeds the 32-bit domain of the twister engine"),
                )
            })?;
            Ok(Engine::Twister(Mt19937::from_matlab_seed(word)))
        } else {
            Ok(Engine::Lcg(mix_seed(seed)))
        }
    }

    /// `rng default` / `reset_rng` 的零点：默认 = MATLAB `rng(0)`（首字 5489）。
    pub(crate) fn default_for_active() -> Self {
        if twister_enabled() {
            Engine::Twister(Mt19937::from_matlab_seed(0))
        } else {
            Engine::Lcg(DEFAULT_RNG_SEED)
        }
    }

    pub(crate) fn next_uniform(&mut self) -> f64 {
        match self {
            Engine::Lcg(state) => {
                let word = next_lcg_u64(state);
                ((word >> RNG_SHIFT) as f64) * RNG_SCALE
            }
            Engine::Twister(mt) => mt.next_double(),
        }
    }

    /// 一个 64 位字：LCG 直接取状态（与原实现一致）；MT 用相邻两字拼接。
    fn next_u64_word(&mut self) -> u64 {
        match self {
            Engine::Lcg(state) => next_lcg_u64(state),
            Engine::Twister(mt) => {
                let lo = u64::from(mt.next_u32());
                let hi = u64::from(mt.next_u32());
                lo | (hi << 32)
            }
        }
    }

    /// 跳过 `len` 个 `rand` 抽样。
    ///
    /// LCG 用跳步公式 O(log n)；MT 无闭式跳步（周期 2^19937-1），按每个 `rand`
    /// 消耗 2 个 32 位字顺序推进——语义等价，代价 O(len)。
    pub(crate) fn skip_uniforms(&mut self, len: u64) {
        match self {
            Engine::Lcg(state) => *state = advance_lcg_state(*state, len),
            Engine::Twister(mt) => {
                for _ in 0..len.saturating_mul(2) {
                    mt.next_u32();
                }
            }
        }
    }

    /// 当前引擎是否恰好等于「刚用 `seed` 播种、尚未抽取」的状态（供 `rand('seed')` 回读）。
    pub(crate) fn matches_seed(&self, seed: u64) -> bool {
        match self {
            Engine::Lcg(state) => *state == mix_seed(seed),
            Engine::Twister(mt) => u32::try_from(seed)
                .map(|word| *mt == Mt19937::from_matlab_seed(word))
                .unwrap_or(false),
        }
    }

    /// 供 GPU provider 播种的 64 位字。
    ///
    /// LCG 即原有 u64 状态（回退臂行为不变）；MT 取 `mt[0] | mt[1] << 32`。
    /// **GPU/`gpuArray` 抽样仍是 LCG 流**，与 CPU 的 MT19937 不同流；MATLAB 的 GPU
    /// 也使用与 CPU 不同的生成器序列，故本轮不扩 `set_rng_state` 的 u64 契约
    /// （见 `docs/kernel-notes.md` 的 GPU/CPU 流差异登记）。
    pub(crate) fn provider_word(&self) -> u64 {
        match self {
            Engine::Lcg(state) => *state,
            Engine::Twister(mt) => u64::from(mt.mt[0]) | (u64::from(mt.mt[1]) << 32),
        }
    }

    pub(crate) fn as_twister(&self) -> Option<&Mt19937> {
        match self {
            Engine::Lcg(_) => None,
            Engine::Twister(mt) => Some(mt),
        }
    }
}

/// 对外的生成器名称：**始终** `"twister"`（MATLAB 的名字）。引擎实现由 [`Engine`] 承载，
/// LCG 只是 `RUNMAT_RNG_ENGINE=lcg` 的显式回退；`rng` 结构体的 `Type` 字段不因回退而改名。
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum RngAlgorithm {
    RunMatLcg,
}

impl RngAlgorithm {
    pub(crate) fn as_str(&self) -> &'static str {
        match self {
            RngAlgorithm::RunMatLcg => "twister",
        }
    }
}

#[derive(Clone, Copy, Debug)]
pub(crate) struct RngSnapshot {
    pub state: Engine,
    pub seed: Option<u64>,
    pub algorithm: RngAlgorithm,
}

impl RngSnapshot {
    pub(crate) fn new(state: Engine, seed: Option<u64>, algorithm: RngAlgorithm) -> Self {
        Self {
            state,
            seed,
            algorithm,
        }
    }
}

#[derive(Clone, Copy)]
struct GlobalRng {
    state: Engine,
    seed: Option<u64>,
    algorithm: RngAlgorithm,
}

impl GlobalRng {
    fn new() -> Self {
        Self::from(default_snapshot())
    }

    fn snapshot(&self) -> RngSnapshot {
        RngSnapshot {
            state: self.state,
            seed: self.seed,
            algorithm: self.algorithm,
        }
    }
}

impl From<RngSnapshot> for GlobalRng {
    fn from(snapshot: RngSnapshot) -> Self {
        Self {
            state: snapshot.state,
            seed: snapshot.seed,
            algorithm: snapshot.algorithm,
        }
    }
}

static RNG_STATE: OnceLock<Mutex<GlobalRng>> = OnceLock::new();
const LEGACY_TOKEN_BASE: u64 = (1_u64 << 52) + 0x5eed;
const LEGACY_TOKEN_CAPACITY: usize = 1024;

struct LegacyTokenState {
    next: u64,
    entries: HashMap<u64, RngSnapshot>,
    order: VecDeque<u64>,
}

impl LegacyTokenState {
    fn new() -> Self {
        Self {
            next: 0,
            entries: HashMap::new(),
            order: VecDeque::new(),
        }
    }

    fn insert(&mut self, snapshot: RngSnapshot) -> u64 {
        let token = LEGACY_TOKEN_BASE + self.next;
        self.next = self.next.wrapping_add(1);
        if self.entries.insert(token, snapshot).is_none() {
            self.order.push_back(token);
        }
        while self.order.len() > LEGACY_TOKEN_CAPACITY {
            if let Some(oldest) = self.order.pop_front() {
                self.entries.remove(&oldest);
            }
        }
        token
    }
}

static LEGACY_TOKENS: OnceLock<Mutex<LegacyTokenState>> = OnceLock::new();

#[cfg(test)]
static TEST_MUTEX: OnceLock<Mutex<()>> = OnceLock::new();

#[cfg(test)]
pub(crate) fn test_lock() -> &'static Mutex<()> {
    TEST_MUTEX.get_or_init(|| Mutex::new(()))
}

fn rng_state() -> &'static Mutex<GlobalRng> {
    RNG_STATE.get_or_init(|| Mutex::new(GlobalRng::new()))
}

fn legacy_tokens() -> &'static Mutex<LegacyTokenState> {
    LEGACY_TOKENS.get_or_init(|| Mutex::new(LegacyTokenState::new()))
}

fn mix_seed(seed: u64) -> u64 {
    if seed == 0 {
        return DEFAULT_RNG_SEED;
    }
    let mut z = seed.wrapping_add(0x9e3779b97f4a7c15);
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58476d1ce4e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d049bb133111eb);
    let mixed = z ^ (z >> 31);
    if mixed == 0 {
        DEFAULT_RNG_SEED
    } else {
        mixed
    }
}

pub(crate) fn snapshot() -> BuiltinResult<RngSnapshot> {
    rng_state()
        .lock()
        .map(|guard| guard.snapshot())
        .map_err(|_| random_error("rng", "rng: failed to acquire RNG lock"))
}

pub(crate) fn apply_snapshot(snapshot: RngSnapshot) -> BuiltinResult<RngSnapshot> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error("rng", "rng: failed to acquire RNG lock"))?;
    let previous = guard.snapshot();
    guard.state = snapshot.state;
    guard.seed = snapshot.seed;
    guard.algorithm = snapshot.algorithm;
    Ok(previous)
}

pub(crate) fn set_seed(seed: u64) -> BuiltinResult<RngSnapshot> {
    let engine = Engine::for_new_seed(seed)?;
    apply_snapshot(RngSnapshot::new(
        engine,
        Some(seed),
        RngAlgorithm::RunMatLcg,
    ))
}

pub(crate) fn legacy_seed_value() -> BuiltinResult<u64> {
    let snapshot = snapshot()?;
    if let Some(seed) = snapshot.seed {
        if snapshot.state.matches_seed(seed) {
            return Ok(seed);
        }
    }
    let mut tokens = legacy_tokens()
        .lock()
        .map_err(|_| random_error("rand", "rand: failed to acquire legacy RNG token lock"))?;
    Ok(tokens.insert(snapshot))
}

pub(crate) fn set_legacy_seed(seed_or_token: u64) -> BuiltinResult<RngSnapshot> {
    if let Some(snapshot) = legacy_tokens()
        .lock()
        .map_err(|_| random_error("rand", "rand: failed to acquire legacy RNG token lock"))?
        .entries
        .get(&seed_or_token)
        .copied()
    {
        apply_snapshot(snapshot)
    } else {
        set_seed(seed_or_token)
    }
}

pub(crate) fn set_default() -> BuiltinResult<RngSnapshot> {
    apply_snapshot(default_snapshot())
}

pub(crate) fn default_snapshot() -> RngSnapshot {
    RngSnapshot::new(
        Engine::default_for_active(),
        Some(DEFAULT_USER_SEED),
        RngAlgorithm::RunMatLcg,
    )
}

pub(crate) fn generate_uniform(len: usize, label: &str) -> BuiltinResult<Vec<f64>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    for _ in 0..len {
        out.push(guard.state.next_uniform());
    }
    Ok(out)
}

/// Generate unbiased offsets in `0..span` from the authoritative 64-bit RNG stream.
///
/// A span of `2^64` denotes the complete `u64` domain. Smaller spans use
/// rejection before the modulo operation, so no destination value receives an
/// extra source word when the span does not divide `2^64`.
pub(crate) fn generate_integer_offsets(
    span: u128,
    len: usize,
    label: &str,
) -> BuiltinResult<Vec<u64>> {
    if span == 0 || span > (1_u128 << 64) {
        return Err(random_error(
            label,
            format!("{label}: integer sampling span must be in 1..=2^64"),
        ));
    }
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    Ok(generate_integer_offsets_from_state(
        &mut guard.state,
        span,
        len,
    ))
}

fn generate_integer_offsets_from_state(state: &mut Engine, span: u128, len: usize) -> Vec<u64> {
    if span == 1 {
        return vec![0; len];
    }
    if span == (1_u128 << 64) {
        return (0..len).map(|_| state.next_u64_word()).collect();
    }

    let span = span as u64;
    let mut out = Vec::with_capacity(len);
    while out.len() < len {
        let word = state.next_u64_word();
        if let Some(offset) = unbiased_offset_from_word(word, span) {
            out.push(offset);
        }
    }
    out
}

fn unbiased_offset_from_word(word: u64, span: u64) -> Option<u64> {
    debug_assert!(span > 1);
    let rejection_floor = span.wrapping_neg() % span;
    (word >= rejection_floor).then(|| word % span)
}

pub(crate) fn generate_uniform_single(len: usize, label: &str) -> BuiltinResult<Vec<f64>> {
    generate_uniform(len, label).map(|data| {
        data.into_iter()
            .map(|v| {
                let value = v as f32;
                value as f64
            })
            .collect()
    })
}

pub(crate) fn skip_uniform(len: usize, label: &str) -> BuiltinResult<()> {
    if len == 0 {
        return Ok(());
    }
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    guard.state.skip_uniforms(len as u64);
    Ok(())
}

/// LCG 的跳步（jump-ahead）：`delta` 次 `next_lcg_u64` 后的状态，O(log delta)。
fn advance_lcg_state(state: u64, mut delta: u64) -> u64 {
    if delta == 0 {
        return state;
    }
    let mut cur_mult = RNG_MULTIPLIER;
    let mut cur_plus = RNG_INCREMENT;
    let mut acc_mult = 1u64;
    let mut acc_plus = 0u64;
    while delta > 0 {
        if (delta & 1) != 0 {
            acc_mult = acc_mult.wrapping_mul(cur_mult);
            acc_plus = acc_plus.wrapping_mul(cur_mult).wrapping_add(cur_plus);
        }
        cur_plus = cur_plus.wrapping_mul(cur_mult.wrapping_add(1));
        cur_mult = cur_mult.wrapping_mul(cur_mult);
        delta >>= 1;
    }
    acc_mult.wrapping_mul(state).wrapping_add(acc_plus)
}

fn next_lcg_u64(state: &mut u64) -> u64 {
    *state = state
        .wrapping_mul(RNG_MULTIPLIER)
        .wrapping_add(RNG_INCREMENT);
    *state
}

pub(crate) fn generate_complex(len: usize, label: &str) -> BuiltinResult<Vec<(f64, f64)>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    for _ in 0..len {
        let re = guard.state.next_uniform();
        let im = guard.state.next_uniform();
        out.push((re, im));
    }
    Ok(out)
}

fn next_normal_pair(state: &mut Engine) -> (f64, f64) {
    let mut u1 = state.next_uniform();
    if u1 <= 0.0 {
        u1 = MIN_UNIFORM;
    }
    let u2 = state.next_uniform();
    let radius = (-2.0 * u1.ln()).sqrt();
    let angle = 2.0 * PI * u2;
    (radius * angle.cos(), radius * angle.sin())
}

pub(crate) fn generate_exponential(mu: f64, len: usize, label: &str) -> BuiltinResult<Vec<f64>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    for _ in 0..len {
        let u = guard.state.next_uniform().max(MIN_UNIFORM);
        out.push(-mu * u.ln());
    }
    Ok(out)
}

/// Generate one exponential variate per output element, expanding a scalar mean
/// or pairing an array of means elementwise with the shared host stream.
pub(crate) fn generate_exponential_array(
    mu: &[f64],
    len: usize,
    label: &str,
) -> BuiltinResult<Vec<f64>> {
    debug_assert!(mu.len() == 1 || mu.len() == len);
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    for index in 0..len {
        let u = guard.state.next_uniform().max(MIN_UNIFORM);
        let mean = if mu.len() == 1 { mu[0] } else { mu[index] };
        out.push(-mean * u.ln());
    }
    Ok(out)
}

pub(crate) fn generate_normal_scaled(
    mu: f64,
    sigma: f64,
    len: usize,
    label: &str,
) -> BuiltinResult<Vec<f64>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    while out.len() < len {
        let (z0, z1) = next_normal_pair(&mut guard.state);
        out.push(mu + sigma * z0);
        if out.len() < len {
            out.push(mu + sigma * z1);
        }
    }
    Ok(out)
}

pub(crate) fn generate_student_t(nu: &[f64], len: usize, label: &str) -> BuiltinResult<Vec<f64>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    let mut spare_normal = None;
    for idx in 0..len {
        let df = if nu.len() == 1 { nu[0] } else { nu[idx] };
        let z = if let Some(value) = spare_normal.take() {
            value
        } else {
            let (z0, z1) = next_normal_pair(&mut guard.state);
            spare_normal = Some(z1);
            z0
        };
        if df == f64::INFINITY {
            out.push(z);
        } else {
            let chi_square = sample_gamma_shape_scale(&mut guard.state, df / 2.0, 2.0);
            out.push(z / (chi_square / df).sqrt());
        }
    }
    Ok(out)
}

pub(crate) fn generate_gamma_shape_scale(
    shape: &[f64],
    scale: &[f64],
    len: usize,
    label: &str,
) -> BuiltinResult<Vec<f64>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    for idx in 0..len {
        let a = if shape.len() == 1 {
            shape[0]
        } else {
            shape[idx]
        };
        let b = if scale.len() == 1 {
            scale[0]
        } else {
            scale[idx]
        };
        out.push(if a == 0.0 {
            0.0
        } else {
            sample_gamma_shape_scale(&mut guard.state, a, b)
        });
    }
    Ok(out)
}

pub(crate) fn generate_binomial(
    trials: &[f64],
    probability: &[f64],
    len: usize,
    label: &str,
) -> BuiltinResult<Vec<f64>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    for idx in 0..len {
        let n = if trials.len() == 1 {
            trials[0]
        } else {
            trials[idx]
        };
        let p = if probability.len() == 1 {
            probability[0]
        } else {
            probability[idx]
        };
        out.push(sample_binomial(&mut guard.state, n, p));
    }
    Ok(out)
}

pub(crate) fn generate_weibull(
    scale: &[f64],
    shape: &[f64],
    len: usize,
    label: &str,
) -> BuiltinResult<Vec<f64>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    for idx in 0..len {
        let a = if scale.len() == 1 {
            scale[0]
        } else {
            scale[idx]
        };
        let b = if shape.len() == 1 {
            shape[0]
        } else {
            shape[idx]
        };
        let u = guard.state.next_uniform().max(MIN_UNIFORM);
        out.push(a * (-u.ln()).powf(1.0 / b));
    }
    Ok(out)
}

fn sample_gamma_shape_scale(state: &mut Engine, shape: f64, scale: f64) -> f64 {
    if shape < 1.0 {
        let u = state.next_uniform().max(MIN_UNIFORM);
        return sample_gamma_shape_scale(state, shape + 1.0, scale) * u.powf(1.0 / shape);
    }

    let d = shape - 1.0 / 3.0;
    let c = (1.0 / (9.0 * d)).sqrt();
    loop {
        let (x, _) = next_normal_pair(state);
        let v_base = 1.0 + c * x;
        if v_base <= 0.0 {
            continue;
        }
        let v = v_base * v_base * v_base;
        let u = state.next_uniform();
        let x2 = x * x;
        if u < 1.0 - 0.0331 * x2 * x2 || u.ln() < 0.5 * x2 + d * (1.0 - v + v.ln()) {
            return scale * d * v;
        }
    }
}

fn sample_binomial(state: &mut Engine, trials: f64, probability: f64) -> f64 {
    if trials == 0.0 || probability == 0.0 {
        return 0.0;
    }
    if probability == 1.0 {
        return trials;
    }

    let effective_p = probability.min(1.0 - probability);
    let mean = trials * effective_p;
    let sampled = if trials <= 10_000.0 {
        sample_binomial_direct(state, trials as u64, effective_p)
    } else if mean < 30.0 {
        sample_poisson_knuth(state, mean).min(trials)
    } else {
        sample_binomial_normal_approx(state, trials, effective_p)
    };

    if probability <= 0.5 {
        sampled
    } else {
        trials - sampled
    }
}

fn sample_binomial_direct(state: &mut Engine, trials: u64, probability: f64) -> f64 {
    let mut successes = 0_u64;
    for _ in 0..trials {
        if state.next_uniform() < probability {
            successes += 1;
        }
    }
    successes as f64
}

fn sample_poisson_knuth(state: &mut Engine, lambda: f64) -> f64 {
    if lambda <= 0.0 {
        return 0.0;
    }
    let threshold = (-lambda).exp();
    let mut product = 1.0;
    let mut count = 0_u64;
    loop {
        count += 1;
        product *= state.next_uniform().max(MIN_UNIFORM);
        if product <= threshold {
            return (count - 1) as f64;
        }
    }
}

fn sample_binomial_normal_approx(state: &mut Engine, trials: f64, probability: f64) -> f64 {
    let mean = trials * probability;
    let variance = mean * (1.0 - probability);
    if variance <= 0.0 {
        return mean.round().clamp(0.0, trials);
    }
    let (z, _) = next_normal_pair(state);
    (mean + variance.sqrt() * z).round().clamp(0.0, trials)
}

pub(crate) fn generate_uniform_scaled(
    a: f64,
    b: f64,
    len: usize,
    label: &str,
) -> BuiltinResult<Vec<f64>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    for _ in 0..len {
        out.push(a + (b - a) * guard.state.next_uniform());
    }
    Ok(out)
}

pub(crate) fn generate_normal(len: usize, label: &str) -> BuiltinResult<Vec<f64>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    while out.len() < len {
        let (z0, z1) = next_normal_pair(&mut guard.state);
        out.push(z0);
        if out.len() < len {
            out.push(z1);
        }
    }
    Ok(out)
}

pub(crate) fn generate_normal_complex(len: usize, label: &str) -> BuiltinResult<Vec<(f64, f64)>> {
    let mut guard = rng_state()
        .lock()
        .map_err(|_| random_error(label, format!("{label}: failed to acquire RNG lock")))?;
    let mut out = Vec::with_capacity(len);
    for _ in 0..len {
        let (re, im) = next_normal_pair(&mut guard.state);
        out.push((re, im));
    }
    Ok(out)
}

#[cfg(test)]
pub(crate) fn reset_rng() {
    if let Some(mutex) = RNG_STATE.get() {
        if let Ok(mut guard) = mutex.lock() {
            *guard = GlobalRng::from(default_snapshot());
        }
    } else {
        let _ = RNG_STATE.set(Mutex::new(GlobalRng::new()));
    }
    if let Some(mutex) = LEGACY_TOKENS.get() {
        if let Ok(mut guard) = mutex.lock() {
            *guard = LegacyTokenState::new();
        }
    }
}

#[cfg(test)]
pub(crate) fn expected_exponential_sequence(mu: f64, count: usize) -> Vec<f64> {
    let mut engine = Engine::default_for_active();
    let mut seq = Vec::with_capacity(count);
    for _ in 0..count {
        let u = engine.next_uniform().max(MIN_UNIFORM);
        seq.push(-mu * u.ln());
    }
    seq
}

#[cfg(test)]
pub(crate) fn expected_normal_scaled_sequence(mu: f64, sigma: f64, count: usize) -> Vec<f64> {
    let mut engine = Engine::default_for_active();
    let mut seq = Vec::with_capacity(count);
    while seq.len() < count {
        let (z0, z1) = next_normal_pair(&mut engine);
        seq.push(mu + sigma * z0);
        if seq.len() < count {
            seq.push(mu + sigma * z1);
        }
    }
    seq
}

#[cfg(test)]
pub(crate) fn expected_uniform_scaled_sequence(a: f64, b: f64, count: usize) -> Vec<f64> {
    let mut engine = Engine::default_for_active();
    let mut seq = Vec::with_capacity(count);
    for _ in 0..count {
        seq.push(a + (b - a) * engine.next_uniform());
    }
    seq
}

#[cfg(test)]
pub(crate) fn expected_uniform_sequence(count: usize) -> Vec<f64> {
    let mut engine = Engine::default_for_active();
    let mut seq = Vec::with_capacity(count);
    for _ in 0..count {
        seq.push(engine.next_uniform());
    }
    seq
}

#[cfg(test)]
pub(crate) fn expected_integer_offset_sequence(span: u128, count: usize) -> Vec<u64> {
    let mut engine = Engine::default_for_active();
    generate_integer_offsets_from_state(&mut engine, span, count)
}

#[cfg(test)]
pub(crate) fn expected_complex_sequence(count: usize) -> Vec<(f64, f64)> {
    let mut engine = Engine::default_for_active();
    let mut seq = Vec::with_capacity(count);
    for _ in 0..count {
        let re = engine.next_uniform();
        let im = engine.next_uniform();
        seq.push((re, im));
    }
    seq
}

#[cfg(test)]
pub(crate) fn expected_normal_sequence(count: usize) -> Vec<f64> {
    let mut engine = Engine::default_for_active();
    let mut seq = Vec::with_capacity(count);
    while seq.len() < count {
        let (z0, z1) = next_normal_pair(&mut engine);
        seq.push(z0);
        if seq.len() < count {
            seq.push(z1);
        }
    }
    seq
}

#[cfg(test)]
pub(crate) fn expected_complex_normal_sequence(count: usize) -> Vec<(f64, f64)> {
    let mut engine = Engine::default_for_active();
    let mut seq = Vec::with_capacity(count);
    for _ in 0..count {
        seq.push(next_normal_pair(&mut engine));
    }
    seq
}

#[cfg(test)]
pub(crate) fn test_guard() -> super::test_support::GlobalStateTestGuard {
    super::test_support::global_state_test_guard()
}

#[cfg(test)]
mod integer_offset_tests {
    use super::*;

    #[test]
    fn rejection_floor_removes_the_incomplete_modulo_bucket() {
        let span = 10_u64;
        let rejection_floor = span.wrapping_neg() % span;
        assert_eq!(rejection_floor, 6);
        for word in 0..rejection_floor {
            assert_eq!(unbiased_offset_from_word(word, span), None);
        }
        assert_eq!(unbiased_offset_from_word(6, span), Some(6));
        assert_eq!(unbiased_offset_from_word(10, span), Some(0));
        assert_eq!(unbiased_offset_from_word(u64::MAX, span), Some(5));
        assert_eq!(
            (u128::from(u64::MAX) + 1 - u128::from(rejection_floor)) % 10,
            0
        );
    }

    #[test]
    fn full_width_offsets_preserve_every_rng_word() {
        // 参考侧用 LCG 的自由函数（与 Engine 的 Lcg 分支同源但独立调用），
        // 宿主侧用 Engine；两臂都必须覆盖 2^64 全域而不丢弃任何字。
        let mut word_state = DEFAULT_RNG_SEED;
        let expected: Vec<u64> = (0..32).map(|_| next_lcg_u64(&mut word_state)).collect();
        let mut state = Engine::Lcg(DEFAULT_RNG_SEED);
        assert_eq!(
            generate_integer_offsets_from_state(&mut state, 1_u128 << 64, 32),
            expected
        );
    }

    #[test]
    fn integer_offset_sequences_are_reproducible_for_non_power_of_two_spans() {
        let first = expected_integer_offset_sequence(10, 512);
        let second = expected_integer_offset_sequence(10, 512);
        assert_eq!(first, second);
        assert!(first.iter().all(|value| *value < 10));
        assert!(first.contains(&0));
        assert!(first.contains(&9));
    }
}
