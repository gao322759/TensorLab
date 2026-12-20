# GATE-COVERAGE-MATRIX-R1 — 四个硬门「覆盖了什么 / 没覆盖什么」逐门坐实

- 任务：`TL-GATE-COVERAGE-MATRIX`（platform-eng-lead），2026-12-11 02:29 领取
- 采集窗口：2026-12-11 02:30–02:45 +08:00（每件三元组与行号均在本窗口现采，不照抄历史记录）
- **只读取证**：本单**未运行任何构建**——`cargo fmt --all -- --check`、`cargo check --workspace`、`cargo run -p xtask -- layers`、`cargo test --workspace`、`node tests/toolbox_compare.mjs` **一律未跑**。凡未跑者写「不可判」，绝不写「通过」。
- 唯一实跑的命令是 `cargo metadata --no-deps --offline`（不编译、不改 `Cargo.lock`，见 §0 的 `LOCK_UNCHANGED`）与两个只读枚举脚本（用例分母、rustfmt 配置扫描）。

**一句话结论**：四门对 `third_party\runmat\*`（**46 个 vendored crate**）**全部零覆盖**；其中 `layers` 连它们的 manifest 都不读，`test` 连它们的 `#[cfg(test)]` 都不编，`compare` 的绿灯**只否定 FAIL/CRASH 两类**（WARN / KNOWN / SKIP / TIMEOUT 都不让门变红）。因此「四门全绿」**不能**作为「vendored 代码合规 / 行为已验」的证据——`通过 ≠ 覆盖`。

---

## 0. 现采证据件（全路径 + bytes / LF / CR / sha256）

| 件（全路径） | BYTES | LF | CR | sha256 |
|---|---|---|---|---|
| `F:\软件开发\TensorLab\tools\gates.ps1` | 50,870 | 928 | 928 | `8cc2edd5031093e982b387b16e7c44cd5cc448fe9ee1db681e501c5d716db976` |
| `F:\软件开发\TensorLab\tools\gates.sh` | 16,764 | 413 | 0 | `cb998a41aa574fa0867fd63eb04414ee748b07411fc290ad279d80034b9926b0` |
| `F:\软件开发\TensorLab\tools\xtask\src\main.rs` | 5,773 | 166 | 0 | `bf4447b2c511d06f77a3090fd87abe1b421aac05e17bc7744d40f7d0ebd6210d` |
| `F:\软件开发\TensorLab\tests\toolbox_compare.mjs` | 52,060 | 969 | 0 | `4cccd0eab7c4b4f4d7b8c79f1ce84908c1ccf2f3a1e725ab68b93b015d8b8f35` |
| `F:\软件开发\TensorLab\Cargo.toml` | 4,533 | 106 | 0 | `b195886594e374a04a39a36db21afdacecd9845fca527883237d135ddc77be49` |
| `F:\软件开发\TensorLab\Cargo.lock` | 214,525 | — | — | `b192ad2a49336f91329dfb6999ba7c66df7c18e2afb3b029c883b14868eb4348` |
| `F:\软件开发\TensorLab\tests\toolbox_cases\image.json` | 14,539 | 624 | 0 | `e47a5b5b1f7a1c1dc19d3e3d6a7b2f738ef1b1c382ba42b466f82b6210ed364c` |
| `F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\Cargo.toml` | 8,804 | 455 | 0 | `2e9ccca9f6003f7cc95649aeba8a4b96aa7cdf630d3dbbedf8ded2f8c2431ea5` |
| `F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\Cargo.toml.orig` | 5,389 | 148 | 0 | `b7e460e19af4a78080055bcb440987a98a717cdb414384df872bbef25efee666` |
| `F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\src\compatibility.rs` | 108,306 | 2,419 | 0 | `438311230e77753803d70a4dac131acfe86b477a870d766bd95253d2b18ea705` |
| `F:\软件开发\TensorLab\.tmp\gate-coverage\meta-0225.json`（本单现跑 `cargo metadata --no-deps --offline` 产物） | 32,238 | — | — | `6c787b469ffe635f77abecd5e4d7bd73a631b0cb6a6cee0871883231bedad2d0` |

`cargo metadata` 现跑回执：**EXIT=0**，stdout 32,238 B，stderr **0 B**，`Cargo.lock` sha 前后一致（`LOCK_UNCHANGED=True`）。
解析结果（同一份产物）：`packages=14` / `workspace_members=14` / `workspace_default_members=14` / `targets=43` / **`manifest_path` 含 `third_party` 的包 = 0**。

---

## 1. 矩阵主表（五列：门 × 覆盖路径 × 未覆盖路径 × 状态档 × 判定方式）

| 门 | 覆盖路径（依据） | 未覆盖路径（依据） | 状态档 | 判定方式 |
|---|---|---|---|---|
| **fmt** `cargo fmt --all -- --check`（`gates.ps1:439`） | workspace **14 个成员**的源文件（根 `Cargo.toml:3-18` 的 `members` 14 项；`--all` 的作用域即成员集） | ① `third_party\runmat\*` **46 crate**（非成员：metadata 现采 `third_party` 命中 0）；② `crates/`、`apps/` 内**未被任何 target / `mod` 引用**的 `.rs`（rustfmt 只从 target 根遍历模块） | 实覆盖（TL 成员）/ **未覆盖（vendored 100%）** | 静态读代码（成员集 = 唯一作用域）+ 实跑枚举（rustfmt 配置扫描 0 命中、阳性对照 61 命中）；**fmt 本体未跑** |
| **test** `cargo test --workspace -j 1`（`gates.ps1:482`；可选 `--exclude tl-desktop`，`:483-485`） | 14 个成员的 test / lib / bin target（metadata 现采 `targets=43`，全部属成员） | ① vendored 的 **29 个 `[[test]]`**（`runmat-runtime\Cargo.toml:69-181`）+ 其 **`#[cfg(test)] mod tests`**（`compatibility.rs:146` 起）；② 依赖 crate 只按「非 test cfg」的 lib 编译 ⇒ 任何 `#[cfg(test)]` 代码都不进编译；③ `-ExcludeDesktop` 时整块排除 `tl-desktop` | 实覆盖（14 成员）/ **未覆盖（vendored 全部 test）** | 静态读代码 + metadata 实跑枚举；**test 本体未跑（禁构建窗口）** |
| **layers** `cargo run -p xtask -- layers`（`gates.ps1:448-449`） | 仅 `crates\` 与 `apps\` 下的 **13 个 manifest**（`main.rs:71` `for dir in ["crates","apps"]`；`:99` `starts_with(root.join("apps"))`）的 **`[dependencies]` + `[dev-dependencies]` 直接键**（`:110`、`:115`） | ① `third_party\runmat\*` **46 crate**（walk 根之外，`.orig` 也不读）；② `tools\xtask` 自身（不在 walk 根，且 `:104` 显式 `skip`）；③ **`[build-dependencies]`**（`:110` 未列，构建期依赖的层违规不检查）；④ 根 `Cargo.toml:60-106` 的 `[patch.crates-io]` 47 条 path（layers 完全不看）；⑤ 「依赖是否真的被 `use`」「cfg 条件编译下哪条分支实际参与」——一律不做 | 形式覆盖（对 vendored **零覆盖**）/ 实覆盖（13 个自有 crate 的直接依赖边） | 静态读代码（`:71`/`:99`/`:104`/`:110`/`:119-140`/`:152`）+ 他人横传实跑输出（Leader 07:13 转述 numeric 的 `OK (13 manifests, 54 edges)`）；**本体未跑** |
| **compare** `cargo build -p tl-cli; node tests/toolbox_compare.mjs`（`gates.ps1:499` / `:502`） | `tests\toolbox_cases\*.json` 全量 **32 文件 / 458 函数 / 3,241 例**（`toolbox_compare.mjs:158`、`:189`、`:197-208`、`:217`）中**每个用例声明的 `compare` 变量**的数值（`:768-776`） | ① `compare: []` 的 **1 个函数 / 7 例**（`imnoise`，`image.json:294-311`，`"compare": []` 在 `:296`）——零数值比对；② 所有 `matlab:false` 例（`:741-744`）→ **SKIP＝未校验**；③ abnormal 例里「TL 接受了越界输入」→ **WARN**（`:718-722`）；④ 单例超时 → **TIMEOUT**（`:697-700`）；⑤ **WARN / KNOWN / KNOWN-CASE / SKIP / TIMEOUT 都不让门变红**（退出码只认 FAIL、CRASH：`:969`） | **实覆盖（仅 PASS 桶）/ 形式覆盖（其余桶：计入分母、未验证、不影响红绿）** | 静态读代码 + 实跑枚举（用例分母脚本现采）；**对拍本体未跑（需 `cargo build` + MATLAB）** |

> 另注：`gates.ps1` 里还有第 5 个 stage `check`（`:444` `cargo check --workspace`），不在本单四门范围，故不进矩阵；其覆盖面与 `test` 的“成员集”一致，差别是只编不跑。

---

## 2. 逐门三行（缺一行不放行）

### 2.1 `fmt`

1. **覆盖了什么**：`cargo fmt --all -- --check` 的 `--all` ≡ 「对本 workspace 全部成员跑 rustfmt」。成员集来自根 `F:\软件开发\TensorLab\Cargo.toml:3-18`（14 项）；同一事实由 metadata 现采互证（`workspace_members=14`）。rustfmt 的格式化配置：**全仓 0 个 `rustfmt.toml` / `.rustfmt.toml`**（扫描根与阳性对照见 §8.2）⇒ 无 `ignore` 键、无自定义 edition/style，走默认。
2. **没覆盖了什么**：`third_party\runmat\*` 的 46 个 crate **完全不在集合内**——它们经根 `Cargo.toml:60-106` 的 `[patch.crates-io]` 以 path 依赖进入，**不是 workspace 成员**（metadata 现采 `third_party` 命中 0）。⇒ **vendored 代码无论多不格式化，`fmt` 门永远不会红**；反过来，`fmt` 绿也**不能**说明 vendored 代码格式合规。次级缺口：`crates/`、`apps/` 内若存在未被任何 target / `mod` 引用的孤儿 `.rs`，rustfmt 不会走到（本单未枚举是否存在此类文件 ⇒ 见 §3「不可判」）。
3. **判定方式**：**静态读代码**（成员集 = `--all` 唯一作用域）+ **实跑枚举**（rustfmt 配置文件扫描，含阳性对照）。**fmt 本体未运行**，故「当前是否通过」= 不可判。

### 2.2 `test`

1. **覆盖了什么**：`cargo test --workspace -j $eff`（`:482`，默认 `eff=1`，`:461`）覆盖 14 个成员的 43 个 target（metadata 现采）。
2. **没覆盖了什么**：vendored `runmat-runtime` 有 **29 个 `[[test]]`**（`Cargo.toml:69-181`，`:69`→`:181` 每 4 行一个）与 1 个 `[[bin]]`（`:65`），但它们**不是成员** ⇒ `--workspace` 一个都不编；该 crate 的 `#[cfg(test)] mod tests`（`compatibility.rs:146` 起，内含 `:152`、`:1819`、`:1842`、`:2386` 四处 `include_str!`）**连语法都不进编译**。另：`-ExcludeDesktop`（`:483-485`）会把 `tl-desktop` 整块排除（注释自承「排除不等于通过」）。
3. **判定方式**：**静态读代码 + metadata 实跑枚举**；**test 本体未跑**（禁构建窗口）。

#### 2.2.1 与「324 errors」的关系 —— 这里必须纠正一处前提

- **属实的部分**：324 = 320（结单口径「终值 320 error：E0433×176 / E0195×101 / E0432×35 / 余 8」，出处 `TL-RUNTIME-TEST-TARGET-COMPILE` 结单，测者 **numeric-core-lead**，2026-12-08）+ 4（我本单现采的 4 处 `include_str!`，见 §2.2.2）。
- **不成立的部分**：**这 324 个错误不属于 `cargo test --workspace`**。产生它们的命令原文是 `cargo test -p runmat-runtime optimset -j 1 --offline`（出处 `F:\软件开发\TensorLab\docs\review\2026-12-08-runtime-test-target-compile-s1a.md:105` 与 `:221`，EXIT=101 / 1.27 s / err 123 B）。`-p runmat-runtime` 选的是 **patch 进来的非成员包**；`--workspace` **根本不会选中它**。
- ⇒ 「`gates.ps1:482` 当前必然 EXIT=101（因 324 errors）」这句话**因果不成立**：`--workspace` 不编 vendored 的任何 test target，324 errors 进不了这道门。**门当前是红是绿 = 不可判**（本单禁跑）；但把红归因到 324 errors，是把两条不同命令的结果张冠李戴。
- 这恰好也是「覆盖缺口」的反向表述：**vendored 的 test 能力结构性不可编，而门禁对此完全无感**（既不会因此红，也不会因此绿——它压根不看）。

#### 2.2.2 缺件的逐条 `文件:行` 锚（三条 + 一条附加）

| # | 缺的东西 | 锚到行 | 现采 |
|---|---|---|---|
| ① | `include_str!` 目标目录不存在（4 处 / 2 个路径） | `runmat-runtime\src\compatibility.rs:152`（`../../../docs/getting-started/compatability.md`）、`:1819`、`:1842`、`:2386`（`../../../docs/builtins/meta.json`） | 4 处全部在 `:146` 起的 `#[cfg(test)] mod tests` 内；`Test-Path` 现采：`third_party\docs\getting-started\compatability.md`=False、`third_party\docs\builtins\meta.json`=False、`third_party\docs`=False、`third_party\runmat\docs`=False |
| ② | `tempfile` 无 `[dev-dependencies]` 段 | `runmat-runtime\Cargo.toml` **全 105 个段头内 `[dev-dependencies]` 命中 0**（段头普查：`[package]`×1 / `[features]`×1 / `[lib]`×1 / `[[bin]]`×1 / `[[test]]`×29 / `[dependencies.*]`×55 / `[target.*]`×17 / **`[dev-dependencies*]`×0**）；`tempfile` 键在同文件 0 命中 | 代码侧需求：`src` 内 `tempfile::` **命中 79 行 / 41 个文件**（如 `analysis\tests.rs:863`、`builtins\io\repl_fs\dir.rs:560`） |
| ③ | `runmat_accelerate` 无依赖声明（只有 `-api`） | `runmat-runtime\Cargo.toml:268` 仅有 `[dependencies.runmat-accelerate-api]`；**`runmat-accelerate` 键 0 命中**；`:453` 的 `accelerate-src` 是 macOS BLAS 框架，与它无关 | 代码侧需求：`dispatcher.rs:96`、`builtins\acceleration\gpu\arrayfun.rs:2579` 等使用 `runmat_accelerate::backend::wgpu::provider::…` |
| ④（附加）| `async_trait` 5 站 / `axum` 1 站 同类缺失 | 同一 manifest（同上，0 命中） | 站数引自 `TL-RUNTIME-TEST-TARGET-COMPILE` 结单 §三（**他人测量**，我未复算） |

**为什么值得单独记一行**：`runmat-runtime\Cargo.toml.orig:136` 明写

```
# Enable WGPU-backed tests (tests enable runmat-accelerate's feature through dev-dependencies)
```

而**同一份 `.orig`（148 行）里 `[dev-dependencies]` 段头也是 0 个**（段头：`[package]`@1、`[dependencies]`@14、`[target.*]`@72/76/82/86/89/99、`[features]`@106、`[dependencies.serde_json]`@147）。⇒ 上游注释声明「通过 dev-dependencies 启用」，落地的清单里**没有这个段**。这是「测试侧引用的能力已不存在」的**行号级证据**，比「补了会报错」更靠前一层。

#### 2.2.3 `runmat_accelerate`：feature 定义行号 + 采的是哪个 cfg

- `[features]` 段头在 `runmat-runtime\Cargo.toml:31`；该段内**没有** `runmat_accelerate` 这个 feature 名。段内全部键：`blas-lapack`(32-37)、`blas-only`(38-42)、`default`(43，`= ["plot-core"]`)、`gui`(44-48)、`interaction-test-hooks`(49)、`occt-native`(50)、`occt-wasm-host`(51)、`plot-core`(52)、`plot-web`(53-57)、`test-classes`(58)、`wgpu`(59，**空值 `[]`**）。
- ⇒ `runmat_accelerate` **不是 feature，而是一个 crate 名**（`F:\软件开发\TensorLab\third_party\runmat\runmat-accelerate\` 存在），它没有被列为依赖 ⇒ 使用点必然是 `E0433: undeclared crate or module`。
- **采的是什么 cfg**：本表「`wgpu` 是空 feature `[]`」这一结论采自**清单的 `[features]` 声明（默认集视角）**；`--workspace` 展开/resolver v2 之后的**实际 cfg 集合**我**没有**取得（要 `cargo tree -e features` 或 `cargo metadata` 带依赖图，后者需要联网索引里没有的 `blas`/`lapack`，结单已实测失败）。**两者可能不同**：`wgpu = []` 在声明层不引入任何 `dep:`，故展开后也不会凭空产生 `runmat_accelerate`——但这是**推理**，不是实测 ⇒ 归 §4「推定」。

### 2.3 `layers`

1. **覆盖了什么**：`tools\xtask\src\main.rs:71` 只 walk 两个根 —— `for dir in ["crates", "apps"]`；`:99` `let is_app = manifest.starts_with(root.join("apps"))`；每个发现到的 manifest 取 `[dependencies]`+`[dev-dependencies]` 键（`:110-115`），内层依赖再按 `layer_of` 严格降序校验（`:134-139`），`L0_ALLOWED_EXTERNAL` 白名单校验（`:122`），layer-map 里的 crate 必须存在（`:143-148`）。输出面：`":152 "xtask layers: {status} ({n} manifests, {checked} dependency edges checked)"`、`:165 "layering invariants hold"`；`gates.ps1:449` 的期望串是「13 manifests, 54 dependency edges checked」。
2. **没覆盖了什么**：**`third_party\runmat\*` 的 46 个 crate 一个都不读**——它们不在 walk 根之下，也不经任何 glob 进入。连带：`[build-dependencies]`（`:110` 未列）、根 `Cargo.toml:60-106` 的 `[patch.crates-io]` 47 条 path、`tools\xtask` 自身（不在 walk 根 + `:104` 显式 skip）、以及「依赖是否真被 `use`」。
3. **判定方式**：**静态读代码**（行号见上）+ **他人横传的实跑输出**（`OK (13 manifests, 54 edges)`，转述自 Leader 02:13 任务正文，实跑者 numeric-core-lead；本单未跑，需 `cargo run` ⇒ 禁）。

**「通过 ≠ 覆盖」的实证形态（Leader 已在 sparse 单上撞到）**：`ishermitian` 等四个函数的实现落在 vendored `runmat-runtime\...\linalg\structure\`，`xtask layers` 对它们**零覆盖**，却给出 `OK`。数量核对：`13 manifests` = 10（`crates/`）+ 3（`apps/`）= 13；它**比成员数 14 少 1，少掉的正是 `tools/xtask`**——所以「13」这个数字本身就是「覆盖面比成员集更窄」的指纹。

### 2.4 `compare`（对拍门）

1. **覆盖了什么**：`toolbox_compare.mjs:158` `readdirSync(casesDir).filter(f => f.endsWith(".json"))` ⇒ 分母 = `tests\toolbox_cases\` 下**全部 32 个 json**；`:189` 只受 `--category` 过滤（默认不过滤）；`:197-208` 每个函数的 `normal/boundary/abnormal` 各成用例；`:217` `compare: fn.compare || []`；`:768-776` 只比对**用例声明的 `compare` 变量**的 `abs/rel` 与 shape。
2. **没覆盖了什么**（这一节是本门的核心风险）：
   - `compare: []`：**1 个函数 / 7 例** —— `imnoise`（`image.json:294-311`，`"compare": []` 在 `:296`）。零数值比对。
   - `matlab:false`：`:741-744` → **SKIP（未校验）**，永不计 PASS，但**也不让门红**。
   - abnormal 例「TL 接受越界输入」：`:718-722` → **WARN**，**不让门红**。
   - 单例超时：`:697-700` → **TIMEOUT**，**不让门红**。
   - 门的红绿定义：`:969` `process.exit(counts.FAIL > 0 || counts.CRASH > 0 ? 1 : 0)` ⇒ **只有 FAIL / CRASH 会让门变红**；另有 `:967` `exit(3)` 用于 known 声明错误、`:155` `exit(1)` 用于 abort。
   - 未覆盖的「维度」：identifier 之外的语义（TL 单一 `RunMat:<fn>:InvalidInput` 覆盖 ML 多种 ID 属另一单）、三端/UI、以及**用例文件本身缺条目**的函数（分母是「已写进 json 的函数」，不是 MATLAB 函数全集）。
3. **判定方式**：**静态读代码**（行号见上）+ **实跑枚举**（我现采的用例分母脚本，§8.3）。对拍本体未跑（要 `cargo build -p tl-cli`，禁）。

#### 2.4.1 `compare: []` 到底算不算「覆盖」—— 机制级答案

`verdict` 初值是 `"PASS"`（`:687`）。若一个用例 `compare: []` 且 `matlab: true`、且两侧都 `ok`，则走到最后的 `else`（`:765-795`）：循环体执行 **0 次** ⇒ `errors` 为空、`shapeOk` 保持 true ⇒ **verdict 仍是 `PASS`**，detail 打印 `max_abs=0.000e+0 max_rel=0.000e+0`。
⇒ **结构上存在「零比对橡皮章 PASS」**。现存实例数：**0**（唯一的空 `compare` 函数 `imnoise` 同时是 `matlab:false`，落 SKIP）。所以现在没被利用，但机制在，任何一次「把某函数的 compare 清空而忘了改 matlab」都会静默变成 PASS。

---

## 3. 「不可判」清单（同样带依据）

| # | 项 | 为什么不可判 | 缺的是什么观测能力 |
|---|---|---|---|
| U1 | 四门**当前各自的真实红绿** | 本单禁跑 `fmt`/`check`/`layers`/`test`/`compare` 本体 | 一次允许的构建窗口（会写 `target\`） |
| U2 | `cargo test --workspace` 现在是否红/绿 | 同上；且 324 errors 与本门无关（§2.2.1） | 同上 |
| U3 | `crates/`、`apps/` 内是否存在「未被任何 target/mod 引用的孤儿 `.rs`」（`fmt` 的次级缺口是否实例化） | 需要按模块树建模，本单未做 | rustfmt 的模块遍历清单（`rustfmt --check --emit files` 之类），或人工模块图 |
| U4 | `layers` 的 `54 dependency edges` 与现树的边数是否仍一致 | 需跑 `cargo run -p xtask -- layers`（要构建） | 构建窗口 |
| U5 | `compare` 门当前 PASS/WARN/SKIP/KNOWN/TIMEOUT 的分布 | 需跑对拍（`cargo build -p tl-cli` + MATLAB R2026a） | 构建窗口 + MATLAB |
| U6 | `wgpu = []` 展开后（resolver v2）是否仍不引入 `runmat_accelerate` | 需要 `cargo tree -e features` / 带图的 metadata；带图解析要求 `blas`/`lapack` 可解析，而离线索引无它们（结单已实测失败） | 联网一次 `cargo fetch`，或用户授权的成员化实验 |

---

## 4. 「推定，未落到行」独立栏

| # | 推定内容 | 落到哪一步为止 | 缺什么才能升格 |
|---|---|---|---|
| S1 | 「324 = 320 + 4」这个加总关系 | 320 有结单口径（**numeric-core-lead**，2026-12-08）；4 处 `include_str!` 有我的行号（§2.2.2 ①）；**两者是否在同一次运行的同一计数里**未复算 | 一次该命令的原始输出（禁跑） |
| S2 | `async_trait`×5 / `axum`×1 的站数 | 引自结单 §三（他人测量），我未复算 | 一次 `grep` 计数（成本低，但属该单范围） |
| S3 | 「vendored 少了一层目录」（上游 `crates/runmat-runtime/` → 此处 `runmat-runtime/`），故 `../../../docs` 多上跳一层落到 `third_party\docs` | 算术可证：`src/../../../docs` = `third_party\docs`（`Test-Path`=False）；`third_party\runmat\crates` 不存在（`Test-Path`=False） | 上游仓的目录布局证据（本机无 git、无 `.git`） |
| S4 | `wgpu = []` 在展开后仍不产生 `runmat_accelerate`（§2.2.3） | 声明层已确证；展开层未取 | 见 U6 |
| S5 | `layers` 对 vendored 零覆盖「已由现实验证」（Leader 在 sparse 单上的 `ishermitian` 撞车） | 引自 Leader 02:29 消息，我未复采该单 | 该单产物路径与行号 |

---

## 5. 量化（本机现采，口径写死）

- 对拍分母：**32 个用例文件 / 458 个函数 / 3,241 个用例**（= 各函数 `normal + boundary + abnormal` 条目数之和；口径见 §8.3 脚本）。
- 空 `compare` 函数：**1 个 / 7 例**（`imnoise`），其中 `matlab:true` 的 **0 个** ⇒ §2.4.1 的橡皮章机制**当前实例化 0 次**。
- rustfmt 配置：**0 命中**（扫描 7 个根、合计 8,087 个文件；阳性对照 `Cargo.toml` 命中 61）。
- `tempfile::` 使用面：**79 行 / 41 文件**；`runmat-runtime` 清单段头：**105 个，`[dev-dependencies]`=0**。
- workspace：成员 **14**、targets **43**、`third_party` 包 **0**。

---

## 6. 与 Leader 前提不一致的一处（提交裁决，不自行和解）

- Leader 02:29 表述：「**`gates.ps1:482` 当前必然 `EXIT=101`，324 error**」。
- 我的现采结论：**324 errors 属于 `cargo test -p runmat-runtime optimset -j 1 --offline`**（`…-s1a.md:105`、`:221`），**不属于** `cargo test --workspace`；`--workspace` 不选中非成员包，其 test cfg 从不进编译。⇒ 该句的**因果**不成立；门本身红绿仍为不可判（U1/U2）。
- 两种口径的共同点（都成立）：vendored 的 test 能力**结构性不可编**，且**门禁对此无感**——所以「跑过且 OK」不能拿来当 vendored 行为证据。这一点与本单主旨一致，我没有推翻它，只把「谁红、为什么红」摆正。

---

## 7. 建议（均需用户/Leader 裁决，本单不实施、不改尺子）

1. 矩阵落地形态建议写进 `docs/testing/` 或 `gates-semantics`：**每门必须带「覆盖了什么 / 没覆盖什么」两行**，否则「全绿」按不完整结论处理（`通过 ≠ 覆盖`）。
2. `layers` 若要作 vendored 合规证据，需先扩 walk 根或另建一条「vendored 只读层」检查——**属尺子变更，须用户批**。
3. `compare` 的 `exit` 判据若要把 TIMEOUT / WARN 纳入红，**属尺子变更，须用户批**；当前状态先按「WARN/TIMEOUT 不计失败」写进口径文档，避免「绿灯＝3,241 条都比过」的误读。
4. `compare: []` + `matlab:true` 的橡皮章 PASS：建议在 runner 侧 fail-closed（空 `compare` 且 `matlab:true` 直接 abort）——**同属尺子变更，须用户批**；当前不动。
5. `runmat-runtime` 单测能力恢复仍需用户在「联网一次让 optional 依赖进索引」与「接受它不能作为成员」之间裁（沿用 `TL-RUNTIME-TEST-TARGET-COMPILE` §三）。

---

## 8. 命令与输出原文（可复核）

### 8.1 `cargo metadata --no-deps --offline`

```
EXIT=0
OUT_BYTES=32238 ERR_BYTES=0
OUT_SHA=6C787B469FFE635F77ABECD5E4D7BD73A631B0CB6A6CEE0871883231BEDAD2D0
LOCK_UNCHANGED=True
packages=14 workspace_members=14 workspace_default_members=14
third_party_manifest_hits=0
targets_total=43
member_names=tl-types,tl-linalg,tl-mesh,tl-kernel,tl-parser,tl-interpreter,tl-jit,tl-mex,tl-toolbox,tl-commands,tl-cli,tl-mcp-server,tl-desktop,xtask
```

（`Start-Process -RedirectStandardOutput` 写法，规避坑 88：不用 `>` 接原生 stdout。）

### 8.2 rustfmt 配置扫描（含阳性对照）

```
ROOT=crates | FILES=47 | FMT_HITS=0 | POS_CTRL_CargoToml=10
ROOT=apps | FILES=25 | FMT_HITS=0 | POS_CTRL_CargoToml=3
ROOT=tools | FILES=70 | FMT_HITS=0 | POS_CTRL_CargoToml=1
ROOT=tests | FILES=101 | FMT_HITS=0 | POS_CTRL_CargoToml=0
ROOT=third_party\runmat | FILES=3623 | FMT_HITS=0 | POS_CTRL_CargoToml=46
ROOT=docs | FILES=4203 | FMT_HITS=0 | POS_CTRL_CargoToml=0
ROOT=.(non-recursive) | FILES=18 | FMT_HITS=0 | POS_CTRL_CargoToml=1
ANCESTOR_FMT: F:\软件开发\ exists=False / .rustfmt.toml exists=False ; F:\rustfmt.toml exists=False / F:\.rustfmt.toml exists=False
```

扫描口径：`Get-ChildItem -Recurse -Force -File`，匹配 `-Name -eq 'rustfmt.toml' -or -Name -eq '.rustfmt.toml'`（`-Force` 才看得见点文件）。阳性对照同批同一过滤器换 `Cargo.toml`，合计 61 命中 ⇒ 过滤器本身有效。

### 8.3 对拍用例分母枚举

```
TOTAL | files=32 | functions=458 | cases=3241 | compare_empty_fn=1 | compare_empty_and_matlab_true_fn=0 | cases_in_empty_fn=7 | cases_in_empty_and_matlab_true_fn=0
```

口径：`[IO.File]::ReadAllText(path, UTF8) | ConvertFrom-Json`（不经管道解码，规避坑 88）；`cases = normal.Count + boundary.Count + abnormal.Count`。

### 8.4 行号速查（全部来自本窗口读取）

- `gates.ps1`：`:439` fmt、`:444` check、`:448-449` layers（含期望串「13 manifests, 54 dependency edges」）、`:461` 默认 `eff=1`、`:482`/`:484` test、`:483-485` `-ExcludeDesktop`、`:494-496` 缺 node → SKIP、`:499`/`:502` compare、`:253-298` `Invoke-Gate`（判据 `:272` `$rc -eq 0 → PASS`）、`:341-372` `Assert-CanBuild`（被拒 = **FAIL rc=4**，既非通过也非 SKIP）、`:265` `2>&1 | Tee-Object`（原生输出经管道，坑 88 同族书写面）。
- `tools\xtask\src\main.rs`：`:59` 跳过 `.` 开头 / `target` / `node_modules` / `icons`、`:71` walk 根 `["crates","apps"]`、`:99` `starts_with(root.join("apps"))`、`:104` skip `xtask`、`:110` 只看 `dependencies`+`dev-dependencies`、`:122` L0 白名单、`:134-139` 层序、`:143-148` layer-map 存在性、`:152`/`:165` 输出面。
- `tests\toolbox_compare.mjs`：`:66` `casesDir`、`:158` 分母、`:189` 过滤、`:197-208` 用例生成、`:217` `compare: fn.compare || []`、`:218` `matlab: fn.matlab !== false`、`:687` 初值 PASS、`:697-700` TIMEOUT、`:718-722` WARN、`:741-744` matlab:false→SKIP、`:765-795` 数值比对与判定、`:769` `maxError`、`:967`/`:969` 退出码。
- `third_party\runmat\runmat-runtime\Cargo.toml`：`:31` `[features]`、`:43` `default=["plot-core"]`、`:59` `wgpu = []`、`:65` `[[bin]]`、`:69-181` 29 个 `[[test]]`、`:268` `[dependencies.runmat-accelerate-api]`、`:453` `[target.'cfg(target_os="macos")'.dependencies.accelerate-src]`。
- `third_party\runmat\runmat-runtime\Cargo.toml.orig:136`：注释「tests enable runmat-accelerate's feature through dev-dependencies」；同一文件 `[dev-dependencies]` 段头 0 个。
- `third_party\runmat\runmat-runtime\src\compatibility.rs`：`:146` `#[cfg(test)]`、`:152`/`:1819`/`:1842`/`:2386` 四处 `include_str!`。

### 8.5 一条口径实例（本文件自身即样本）

本文件是 **UTF-8 无 BOM / 纯 LF**。写入后**初采**（即本节追加之前那一刻，下同）：
`[IO.File]::ReadAllLines()` = **221** 行，`(Get-Content).Count` 默认编码 = **155** 行，差值 **66 行**；`Get-Content -Encoding UTF8` = **221**（与 ReadAllLines 一致），`SPLIT_LF` = 222（纯 LF 文件末尾多出的空段）。
⇒ **口径 A 必须写全 `Get-Content -Encoding UTF8`**：不带编码时，PS 5.1 按 ANSI/GBK 解码，读坏 CJK 的同时**连行数都对不上**——两个口径的差异不止在字节层。（同族：坑 84 读侧坏正文、坑 88 管道解码坏字节。）
注：本节追加后行数已变，**引用时必须现采**，不要照抄这两个数。

---

**结论**：`GO-WITH-RISK`（作为「覆盖矩阵」这项交付本身可放行）；四门对 vendored 代码**零覆盖**这一事实，必须随任何「门禁全绿」的结论一并披露，否则绿灯的含义比看起来窄得多。本单未改任何代码 / 尺子 / 用例。

---

## 9. 追加订正（Leader 2026-12-11 02:34 裁决，纯追加，不改上文任何字）

### 9.1 撤回一条 Leader 断言，并锁定新口径

- **原表述（Leader，2026-12-11 02:29 消息）**：「`gates.ps1:482` 当前必然 `EXIT=101`，324 error」，且「缺件的三条原因逐条挂 `文件:行`」是建立在该断言上的。
- **撤回理由**：`third_party\runmat\*` **不是 workspace 成员**（`cargo metadata --no-deps` 现采 `manifest_path` 含 `third_party` 的包 = **0**，§0）；`cargo test --workspace` 只选成员 ⇒ **不选它**，其 test cfg 从不进编译。那 324 条（320 + 4）实测口径是 **`cargo test -p runmat-runtime optimset -j 1 --offline`**（出处 `F:\软件开发\TensorLab\docs\review\2026-12-08-runtime-test-target-compile-s1a.md:105`、`:221`），**不会出现在 `gates.ps1:482` 的编译里**。
- **现行口径（立即生效，取代上述断言）**：**「`gates.ps1:482` 的 `cargo test` 当前红绿未测·不可判（本单禁跑）」**。此后任何引用一律按此写；**不得**再出现「必然 EXIT=101 因 324」，也不得把 324 当作该门的失败原因。Leader 已确认这是他本轮第 16 条错账，并已向用户同步订正。

### 9.2 `.orig:136` 那条自证作废，降为观察

- §2.2.2 表下「`runmat-runtime\Cargo.toml.orig:136` 的注释 ⇒ 上游声明通过 dev-dependencies 启用 ⇒ 能力已不存在」中，**「据此可证」的推理作废**。
- 该行只保留为**观察**：**「上游注释与现状不符」**——注释写「tests enable runmat-accelerate's feature through dev-dependencies」，而同文件 `[dev-dependencies]` 段头 0 个。它能说明「注释与清单不一致」，**不能**单独证明「上游曾经有、现在没有」，也不能替代 `E0433` 的运行期证据。
- **`tempfile` 的口径原话保留不动**：「查过 105 个段头、`[dev-dependencies]`×0」。

### 9.3 `runmat_accelerate` 维持「推定」，不加好看的话

- 结论保持 §2.2.3 + §4 S4：**声明层已确证无该 feature、无该依赖键；`--workspace` 展开层未取**（需带图 metadata，离线索引缺 `blas`/`lapack`，结单已实测失败）。
- **明确禁止**补写「实际未启用 / 已确认不生效」之类未测结论；要升格只能先拿到展开层证据（U6）。

