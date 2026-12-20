# S1a 清单（A+B+C+E，不含 D）—— 待 Leader 放行窗口后执行

> 作者：numeric-core-lead　时间：2026-12-08 23:1x
> 前置：S0 见 `2026-12-08-runtime-test-target-compile-s0.md`。本文件只写**要改哪个文件、加哪几行**，**尚未执行任何改动**（窗口归 app-ide）。
> 口径：错误计数一律锚定行首 `(?m)^error\[(E\d{4})\]`，基线 `error[`=**320** / `^error`=**325** / `test result:`=**0**。

## 1. 改动清单（共 2 个文件、2 处）

### 改动 1 — `third_party\runmat\runmat-runtime\Cargo.toml`（追加 `[dev-dependencies]` 段）

该文件当前 **455 行 / 8,804 B / mtime 2026-11-25 10:00:31**，末三行是：

```
453  [target.'cfg(target_os = "macos")'.dependencies.accelerate-src]
454  version = "0.3"
455  optional = true
```

**在文件末尾（第 455 行之后）追加 11 行**（空行算在内），一字不改既有内容：

```toml

[dev-dependencies.async-trait]
version = "0.1"

[dev-dependencies.tempfile]
version = "=3.23.0"

[dev-dependencies.axum]
version = "=0.8.9"
```

为什么这样写：

| 决定 | 依据 |
|---|---|
| 用 `[dev-dependencies.xxx]` 分节形式 | 与这份 manifest 现有的 `[dependencies.anyhow]` 风格一致（该文件是 cargo 规范化产物），不引入另一种写法 |
| `async-trait = "0.1"` | 工作区 `Cargo.lock` **已有** `async-trait 0.1.92`（L360），解析会复用它 ⇒ **零新增 crate** |
| `tempfile = "=3.23.0"` | 按 Leader R1：与本地 registry cache 的 `tempfile-3.23.0.crate` **精确对齐**；精确 pin 是为了离线解析确定（不 pin 可能解析到未缓存的新版本而失败） |
| `axum = "=0.8.9"` | 同上，cache 有 `axum-0.8.9.crate` + `axum-core-0.5.6.crate`；仅 1 个引用站点（`io\data\mod.rs:3699` `use axum::{Json, Router};`），`Router`/`Json` 在默认 features 内，**不额外开 feature** |

### 改动 2 — `third_party\runmat\runmat-runtime\src\builtins\math\bvp\bvpxtend.rs:147`（E 条）

现状（L147–152）：

```rust
struct SolutionData {
    x: Vec<f64>,
    y: Vec<f64>,
    yp: Vec<f64>,
    n: usize,
}
```

改为在结构体上方**插入一行**：

```diff
+#[derive(Debug)]
 struct SolutionData {
```

**为什么这不是"测试侧迁就"**：

1. `SolutionData` 是**私有**结构体（`struct`，**不是** `pub struct`）⇒ 这是 crate 内部类型，**公开 API 面零变化**，不涉及任何外部契约。
2. 需要 `Debug` 的原因在 `Result::expect_err` 的**类型约束**上：`expect_err` 要求 `T: Debug`（`T` = `SolutionData`），与"要不要打印 Ok 值"无关——测试断言的是**错误路径**（`parse_solution(&Value::Num(1.0))` 必须报错），但该 bound 无条件成立。rustc 自己给的 help 就是 `consider annotating bvpxtend::SolutionData with #[derive(Debug)]`。
3. 四个字段 `Vec<f64>`×3 + `usize` 全部实现了 `Debug` ⇒ 派生可直接编过，不会连带要求别的 derive。

## 2. 依赖面变更（单列，按 Leader R1/R2 要求）

### 2.1 新增 crate 名单

| crate | 是否新增 | 版本 | 离线可得性核对 |
|---|---|---|---|
| `async-trait` | **否**（lock 已有 0.1.92） | 0.1 | 已在图中 |
| `tempfile` | **是** | 3.23.0 | cache 有 `tempfile-3.23.0.crate`；其传递依赖 `fastrand` / `rustix` / `once_cell` **均已在 lock**（L1927 / L5978 / L4303） |
| `axum` | **是** | 0.8.9 | cache 有 `axum-0.8.9.crate`、`axum-core-0.5.6.crate`；其传递依赖核对：`http`/`http-body`/`http-body-util`/`hyper`/`hyper-util`/`tower`/`tower-service`/`tower-layer`/`bytes`/`mime`/`percent-encoding`/`pin-project-lite`/`serde_json`/`serde_urlencoded`/`sync_wrapper` **均已在 lock**；`matchit 0.8.4`、`itertools 0.14/0.15`、`serde_path_to_error 0.1.16` **不在 lock 但已在 cache** |

⇒ 需落到 lock 的**新 crate 数量**：`tempfile` 1 个 + `axum`、`axum-core`、`matchit`、`itertools`、`serde_path_to_error` 5 个 = **6 个新增 crate 条目**（不含已存在的 `async-trait`）。**实际数字以执行后 `Cargo.lock` 前后 diff 为准**，届时逐条列出，不预先声称。

### 2.2 `Cargo.lock` 前后 diff（执行时贴）

执行顺序（**必须在改 manifest 前**先备份 lock 副本到 `.tmp\`，diff 才可复现）：

1. 复制 `Cargo.lock` → `.tmp\optimset\Cargo.lock.before`（214,525 B / mtime 2026-12-03 22:23:03 / 三元组届时登记）；
2. 改 manifest（改动 1 + 改动 2）；
3. `cargo metadata --offline --format-version 1 > NUL`（只解析、不编译，用来更新 lock）——**若这一步因缺索引而失败，立刻停手报 Leader，不硬来**；
4. `fc /n` 或 PowerShell `Compare-Object` 出 diff，贴原文。

### 2.3 test target 编译时长前后对比

- 基线：`unittest_v3` 那轮 **22:30:12 → 22:59:13（被终止）**，未跑完，**没有可用的完成时长** ⇒ 基线必须**重新测**：S1a 用 `Measure-Command` 或 done.txt 的 `START=`/`END=` 差值给出本次实际耗时，并如实标注"基线缺失（v3 被终止，未取得完成时长），故只能给本次绝对值，不给前后对比"。**不许拿被终止的轮次当时长基线。**

## 3. S1a 的判决口径（这一步是用来检验我 S0 判断的）

- **预期剩余错误 = 177 条，且全部来自 `runmat_accelerate`**（`E0433`×176 + `E0432`×1 @ `common\residency.rs:124`）。
- **关键判别**：Leader 消息里写的"320 → 约 143"应理解为**消除 143 条**（101+28+8+5+1），剩余是 **177**，不是"降到 143"。320 − 143 = 177。这一点必须写清，否则账对不上会被当成漏修。
- **自证条件**：`E0195` 必须从 101 **降到 0**。若不为 0 ⇒ 我在 S0 §3 的"假签名"链条判断错了 ⇒ **立刻停手回头查**，不许继续加 D 掩盖。
- 同轮还要看：`E0432` 必须从 35 降到 **1**（只剩 `runmat_accelerate` 那条）；`E0433` 保持 176；`E0277`/`E0599`/`E0308` 逐条登记（E 条应消掉 `E0277`×1；`E0599`/`E0308` 那 5 条按 Leader 要求**重编后**再判，不预设消失）。
- **S1a 阶段编译仍会失败**（D 的 177 条还在）⇒ `test result:` 预期 **0 条**，报告里逐 target 写"缺失"，并且**不许**把 S1a 说成"能编过"。

## 4. 两部分驱动脚本（硬要求：两个阶段各自独立、各自 `done.txt`）

沿用坑 46 的**前置重定向**写法（`>>"file" echo EXIT=%ERRORLEVEL%`），四行 = `START=` / `CMD=` / `EXIT=` / `END=`：

- `s1a_test.cmd`：`cargo test -p runmat-runtime optimset -j 1`（stderr→`s1a_test.err.log`、stdout→`s1a_test.out.log`、`done.txt`→`s1a_test.done.txt`）
- `s1b_test.cmd`：同命令，产物前缀 `s1b_test.*`（**独立脚本，不与 S1a 串跑**）
- 均用 WMI `Win32_Process Create` 分离启动；`-j 1`（省内存，坑 39：不改 `CARGO_PROFILE_*`）

## 5. 明确不做

- 不 `#[ignore]`、不 `#[cfg(any())]`、不删任何测试、不改任何断言。
- 不改 `CARGO_PROFILE_*`。
- 不在 S1a 里顺带加 D（`runmat-accelerate`）。
- 不动 `target\` 里已有产物（不 clean、不取指纹）。
- 不把"错误不在 `math\optim`"当作"不是本批引入"的证明；E 条所在 `bvpxtend.rs` mtime **2026-11-26 13:39:11**，结论写**不可判**，不写"预存在"也不写"本批引入"。

## 6. 风险

| 风险 | 处置 |
|---|---|
| 离线解析失败（axum 传递依赖索引缺失） | `cargo metadata --offline` 失败即停手报告，不联网硬拉 |
| `Cargo.lock` 更新后其它 crate 版本被抬高 | 用前后 diff 逐条列出；若发现与本单无关的版本漂移，先报告再决定 |
| 加 `tempfile` 后 `tempdir()` 行为与既有测试预期不符 | 首批只跑编译（`cargo test --no-run` 可省时间），编译通过后再跑 |
| 坑 41：上一轮曾被我方外部终止 | 若出现莫名 link/编译错误，先怀疑缓存、先确诊，再 `cargo clean -p` |

## 7. `axum` 那 1 站的身份（Leader 23:11 要求：文件:行、测什么、是否废弃脚手架）

**身份：不是脚手架，是端到端 HTTP 回环测试。**

| 项 | 实测 |
|---|---|
| 报错点 | `builtins\io\data\mod.rs:3699` `use axum::{Json, Router};`（E0432×1） |
| 导入面（同一测试模块） | L3696 `axum::extract::{Query, State}`、L3697 `axum::http::{HeaderMap, StatusCode}`、L3698 `axum::routing::{post, put}`、L3699 `axum::{Json, Router}` |
| 服务端 | `spawn_upload_server()` L4408–4431：`tokio::net::TcpListener::bind((127.0.0.1, 0))` → `Router::new()` 挂 `post`/`put` → `axum::serve(listener, app).with_graceful_shutdown(...)`；请求体 `axum::body::Bytes`（L4395）；handler 用 `Query`/`State`/`HeaderMap`/`StatusCode` |
| 被测对象 | `HttpDataUploadProvider`（L4229，真实现，用 `reqwest::blocking::Client` 打 base_url） |
| 验证内容 | `slice_write_hits_http_server_data_endpoints_with_expected_keys()`（L4919）：数据集切片写入 → HTTP 上传提供者 → 服务端实际收到的端点与 key 断言 |

**为什么它值得保留**：`io\data\mod.rs` 是单一最重的失败文件（`E0433`×18 + `E0195`×32 + tempfile 站点 + 这 1 站 axum）。不给 `axum`，该文件的整个 `#[cfg(test)]` 模块不可编 —— 连里面那批 accelerate in-process provider 测试也一起无法验证。删它等于删测试（禁止项）。

**成本**：需落 lock 的新条目预计 **5** 个（`axum`、`axum-core`、`matchit`、`itertools`、`serde_path_to_error`），全部已在本地 cache；`http` / `http-body` / `http-body-util` / `hyper` / `hyper-util` / `tower` / `tower-service` / `tower-layer` / `mime` / `percent-encoding` / `pin-project-lite` / `serde_urlencoded` / `sync_wrapper` / `bytes` **本来就在 lock**（reqwest 引入）⇒ 边际编译量不大，但确实是"为一站引入一套 web 栈"。

**建议形式（显式最小 feature，不"开够能编就行"）**：

```toml
[dev-dependencies.axum]
version = "=0.8.9"
default-features = false
features = ["json", "query", "tokio", "http1"]
```

- `json` → `Json`；`query` → `Query`；`tokio` → `axum::serve`；`http1` → `post`/`put` 路由；
- **不开** `form` / `ws` / `multipart` / `macros` / `tracing`。
- 注意：测试自身用 `tokio::net::TcpListener`，而本 crate 的 `tokio` 只声明 `features = ["rt"]`；`net` 目前由 reqwest 的 feature 统一间接满足 ⇒ **不擅自给 tokio 加 feature**；若重编报 tokio/`net` 缺失，停手报 Leader 再定。

**最终以 Leader 裁决为准**（他明确：不许静默删、也不许静默加）。

---

## 8. Leader 裁决落地（2026-12-08 23:11:57）

**裁决：按最小 feature 加，照办。** 采纳形式（显式最小 feature）：

```toml
[dev-dependencies.axum]
version = "=0.8.9"
default-features = false
features = ["json", "query", "tokio", "http1"]
```

不开 `form` / `ws` / `multipart` / `macros` / `http2` / `tracing`。

**两条边界（Leader 原文口径）**：

1. feature **只许一条条加，不许回退成 `default-features = true`**。若重编报缺某能力 —— 「停手报我 + 说清缺哪个符号、为什么非加不可」，由 Leader 批；不许「开了能过就行」地一次补一串。
2. **`tokio` 保持不动**。`net` 现在靠 `reqwest` 间接满足，擅自加 `net` 会扩面；若重编报 `tokio::net` 缺失 —— 同样停手报 Leader，不自行补。

**为什么必须给 `axum`，而不是把这条测试改成不依赖 HTTP**（Leader 要求写入报告的一句话；本文档承载）：

> 改成不依赖 HTTP 就等于把「真回环验证」降级成「假 mock」—— 这是**尺子变细**，不是编译问题。

依据：`slice_write_hits_http_server_data_endpoints_with_expected_keys()`（`builtins\io\data\mod.rs:4919`）跑的是真端到端 HTTP 回环 —— 真 `Router`（L4408–4431）+ 真 `HttpDataUploadProvider`（L4229）+ 断言服务端实际收到的端点与 key。它不是废弃实验脚手架，删它＝删测试（禁止项）。

**定稿状态**：S1a 已无未决事项（manifest 11 行、axum 最小 feature、pin 语义、lock diff 口径、`metadata --offline` 先跑、`test result:` 为 0 写「缺失」、E 条均已成定案）。本节之后不再改动，等窗口放行即按本文执行。
---

## 9. 离线闸门实测：`cargo metadata --offline` 失败（硬阻塞，2026-12-08 23:28:27）

两处改动落地后按指令先跑离线闸门，**失败即停手，未联网、未替代执行、未跑构建**：

| 项 | 实测 |
|---|---|
| 驱动 | `.tmp\optimset\s1a_meta.cmd`（前置重定向四行，坑 46 正确形式） |
| `s1a_meta.done.txt` | `START=2026/12/08 周二 23:28:25.30` / `CMD=cargo metadata --offline --format-version 1` / **`EXIT=101`** / `END=2026/12/08 周二 23:28:27.26` |
| `s1a_meta.err.log`（120 B）原文 | `error: failed to download ` + "`errno v0.3.15`" + ` / ` + `Caused by:` + ` / ` + `  attempting to make an HTTP request, but --offline was specified` |
| `s1a_meta.out.log` | 0 B |
| `Cargo.lock` 状态 | **未变**：214,525 B / `B192AD2A49336F91329DFB6999BA7C66DF7C18E2AFB3B029C883B14868EB4348`，与 `.tmp\optimset\Cargo.lock.before` 逐字节一致 ⇒ 无半成品状态 |

**诊断：不是本次追加引起的。**

- `errno 0.3.15`、`rustix 1.1.6` **在锁文件基线 `Cargo.lock.before` 中已存在**（带 checksum `e35d6e78…`、`e5e76742…`）；
- 但本地 registry（`rsproxy.cn-e3de039b2554c837`）的 `cache` 与 `src` 中**都没有 `errno-*` / `rustix-*` 的 `.crate`**，只有 `index\.cache\er\rn\errno`、`index\.cache\ru\st\rustix` 元数据；
- 二者是 unix-only 依赖，Windows 构建从不需要下载 ⇒ 历史构建从未把它们落进 cache；而 `cargo metadata` 为输出完整依赖图**会下载全部包**，于是撞在这个**预存在**的未下载条目上。

**本次新增的 4 个 crate 全部已在 cache**：`async-trait-0.1.92`、`tempfile-3.23.0`、`axum-0.8.9`、`axum-core-0.5.6`；预计新增 lock 条目 `matchit-0.8.4`、`itertools-0.14.0`、`serde_path_to_error-0.1.16` 亦在 cache（另有 `itertools-0.15.0` 可选）。⇒ 本阶段**不需要联网**。

**已上报 Leader 待裁，未自行改方案**：①闸门改 `--no-deps` + 直接 `cargo test --offline`；②授权联网一次 `cargo fetch`；③Leader 另定口径。

**改动落地记录（S1a 两处，纯插入 / 纯追加）**：

- `third_party\runmat\runmat-runtime\Cargo.toml`：8,804 → 9,017 B（+213），LF 455 → 466（+11，口径 B），CR=0，`2E9CCCA9F6003F7CC95649AEBA8A4B96AA7CDF630D3DBBEDF8DED2F8C2431EA5` → `FA091160500403D7724B79BE0A02F489CF6AEF8804141D7331F0F793135A813B`，`PREFIX_MATCH=True`。
- `…\src\builtins\math\bvp\bvpxtend.rs`：14,051 → 14,068 B（+17），LF 437 → 438，CR=0，`6CD668C1200B9C3A9C7D105A09FB1AE902EDABD5959F8CCFE686B388B167289F` → `B96D0CC2000DCB438838E74A94BDF6AC1881F7FE64F652F476CF489B3D39C754`；`struct SolutionData {` 唯一命中（字节偏移 4756），改后 L147 = `#[derive(Debug)]`、L148 = `struct SolutionData {`。
---

## 10. 第二次硬阻塞：`runmat-runtime` 非 workspace 成员，带 `dev-dependencies` 的 test target 被 cargo 直接拒绝（2026-12-08 23:30:42）

按 Leader 23:30:10 裁决执行闸门①，通过后直接跑 build：

| 项 | 实测 |
|---|---|
| `s1a_meta2.cmd` | `cargo metadata --offline --no-deps --format-version 1`，**EXIT=0**（23:30:31.88 → 23:30:31.98），err 0 B，out 32,238 B |
| `s1a_test.cmd` | `cargo test -p runmat-runtime optimset -j 1 --offline`，**EXIT=101**（23:30:41.52 → 23:30:42.79，约 1.27 s），out 0 B，err **123 B** |
| `s1a_test.err.log` 原文 | `error: package ` + "`runmat-runtime`" + ` cannot be tested because it requires dev-dependencies and is not a member of the workspace` |
| `Cargo.lock` | **仍未变**：214,525 B / `B192AD2A49336F91329DFB6999BA7C66DF7C18E2AFB3B029C883B14868EB4348` |

**闸门①的自证边界（比 Leader 的提醒更弱）**：`--no-deps` 的 out.log **不含**任何 `dev-dependencies` / `async-trait` / `tempfile` / `axum` 键（逐项 0 次命中）⇒ 它只列出 14 个工作区成员的 manifest，**根本没有解析 `runmat-runtime` 的 manifest**。故这一跑不能作为关于该 crate 的任何证据，只能算「命令能以 0 退出」。

**结构事实**（根 `Cargo.toml`，106 行，口径 B）：

- L3–L18 `members` = 14 项（`crates/*` 10 + `apps/*` 3 + `tools/xtask`），**不含 `third_party/`**；
- L60 `[patch.crates-io]`，L61–L106 把 46 个 `runmat-*` 全部映射到 `third_party/runmat/<name>`；
- `runmat-runtime\Cargo.toml` **没有** `[workspace]` 表（无「独立成 workspace」的迹象）。

⇒ 该 crate 是**被 patch 的 crates-io 依赖**，不是 workspace 成员；cargo 规定：非成员包一旦声明 `dev-dependencies`，其 test target 不可测。**与 `--offline`、与缓存都无关**（err 里没有任何网络/下载字样）。

**控制组（已有，无需新跑）**：未追加 `dev-dependencies` 时的 v3 轮，该 test target **能编**并产出 320 error ⇒ 本错确实**由本次追加引起**，不是预存在条件。

**三条可选路径（已上报 Leader，未自行实施）**：

- (A) **临时**把 `"third_party/runmat/runmat-runtime"` 加进 `members`，跑完撤掉（成员期 lock 可能变动，需一并处置；它与 `[patch.crates-io]` 指向同一路径，cargo 是否报 patch/member 冲突**未实测**，须授权改根 manifest 才能测）；
- (B) 给该 crate 加 `[workspace]` 表独立成 workspace（会生成第二份 lock、版本可能与主树漂移 ⇒ 破坏「同树」证据纪律，不推荐）；
- (C) 就该 crate 的 test target 在本工作区结构下**不可编**定性，把「缺 dev-dependencies」与「非成员」两条并列写进结论，结构处置交 Leader / platform。
---

## 11. 一次性成员实验（Leader 授权的 (A)）实测：patch/member 不冲突，但离线索引缺 optional 依赖 ⇒ A 无法完成

### 11.1 根 manifest 改动与还原（三元组）

- 改前：4,533 B / LF 106 / CR 0 / `B195886594E374A04A39A36DB21AFDACECD9845FCA527883237D135DDC77BE49`（备份 `.tmp\optimset\root-Cargo.toml.before`，sha 同）
- 改动：在 L17 与 `]` 之间插入 1 行 → L18 = `    "third_party/runmat/runmat-runtime",`
- 改后：4,574 B / LF 107 / CR 0 / `D522F37FD5B75B9B852D875C7794ADEA9843C8CFECACB0F9AD3B15E30115C78B`
- 还原后：4,533 B / LF 106 / `B195886594E374A04A39A36DB21AFDACECD9845FCA527883237D135DDC77BE49`，与备份 `BYTE_EQUAL=True`

### 11.2 步骤 2：先小步验 patch/member 冲突 —— **不冲突**

- `s1a_meta3.cmd`：`cargo metadata --offline --no-deps`，**EXIT=0**（23:33:48.12 → 23:33:48.23，err 0 B，out 58,615 B）
- 该次确实解析了该 crate：out.log 中 `async-trait` / `tempfile` / `axum` **各 1 次命中**、`runmat-runtime` **38 次**；对照改前 `s1a_meta2` 同名关键词各 0 次、out 32,238 B

### 11.3 步骤 3：test 构建 —— **EXIT=101，0.51 s，未进入编译**

- `s1a_test2.cmd`：`cargo test -p runmat-runtime optimset -j 1 --offline`，EXIT=101（23:34:00.33 → 23:34:00.84），out 0 B，err **851 B**
- err 关键原文：
  - `error: no matching package named ` + "`blas`" + ` found`
  - `location searched: ` + "`rsproxy`" + ` index (which is replacing registry ` + "`crates-io`" + `)`
  - `required by package ` + "`runmat-runtime v0.6.2 (F:\...\third_party\runmat\runmat-runtime)`" + `
  - `note: offline mode (via ` + "`--offline`" + `) can sometimes cause surprising resolution failures`
- 另有 1 条 warning：`only one of ` + "`license` or `license-file`" + ` is necessary`

### 11.4 机理：为什么非成员时不报、成为成员就报

- `runmat-runtime\Cargo.toml` L194–L196：`[dependencies.blas] version = "0.22"` + `optional = true`；L419 起 `openblas-src` 亦为 optional
- `Cargo.lock.before` 中 `blas` 命中 **0** 次 ⇒ 这些 optional 依赖从未进入过解析图（没有消费者启用 `blas-lapack` / `blas-only` feature）
- 成为成员后，cargo 必须为成员解析其可选依赖 ⇒ 需索引条目 ⇒ 本地离线索引**没有** `blas` / `lapack` / `openblas-src`：实测 `.cache\bl\as\blas` EXISTS=**False**、`.cache\la\pa\lapack` False、`.cache\op\en\openblas-src` False（``.cache`` 下共 212 个一级目录）
- ⇒ 要过这一关只能联网，已被 Leader 明确否掉

### 11.5 还原后复验（Leader 条件 4 / 5）

- `s1a_meta4.cmd`：`cargo metadata --offline --no-deps`，**EXIT=0**（23:35:05.80 → 23:35:05.90），err 0 B，out **32,238 B**（与改前 `s1a_meta2` 完全同值 ⇒ 成员视图回到 14 项，树已回原状）
- `Cargo.lock` 全程未变：214,525 B / `B192AD2A49336F91329DFB6999BA7C66DF7C18E2AFB3B029C883B14868EB4348`（解析在写 lock 之前就失败 ⇒ 无任何无关 crate 条目变动）

### 11.6 结论：落 (C)，且理由有三条

1. 规范化 manifest 缺失 4 个 `dev-dependencies`（`runmat_accelerate` 177 站 / `tempfile` 28 / `async_trait` 5 / `axum` 1）；
2. 该 crate **非 workspace 成员**，一旦补齐 `dev-dependencies`，cargo 直接拒绝编译其 test target：`cannot be tested because it requires dev-dependencies and is not a member of the workspace`；
3. 实验追加：把它加进 `members` 后，又因 optional 依赖 `blas` / `lapack` / `openblas-src` 在本地离线索引中无条目而解析失败（`no matching package named blas found`）。

**结构性后果（Leader 要求必须写入报告）**：在该工作区结构下，`runmat-runtime` 的 test target **不可编**，因此那 320 条错误**永远无法靠单元测试证明已修**，只能靠 exe 行为取证。这份代价必须写明，不能让后人以为「补一段 dev-dependencies 就完事」。
---

## 12. 回退与收尾（2026-12-08 23:36，Leader 裁决：两处都退）

**两处改动已全部回退，四项验收全绿。**

| 项 | 实测 | 目标值 | 结论 |
|---|---|---|---|
| 1a `runmat-runtime\Cargo.toml` | 8,804 B / LF 455 / CR 0 / `2E9CCCA9F6003F7CC95649AEBA8A4B96AA7CDF630D3DBBEDF8DED2F8C2431EA5` | 同 | MATCH=True |
| 1b `…\math\bvp\bvpxtend.rs` | 14,051 B / LF 437 / CR 0 / `6CD668C1200B9C3A9C7D105A09FB1AE902EDABD5959F8CCFE686B388B167289F` | 同 | MATCH=True |
| 2 `Cargo.lock` | 214,525 B / `B192AD2A49336F91329DFB6999BA7C66DF7C18E2AFB3B029C883B14868EB4348` | 同 | MATCH=True |
| 3 根 `Cargo.toml` | 4,533 B / LF 106 / `B195886594E374A04A39A36DB21AFDACECD9845FCA527883237D135DDC77BE49` | 同 | MATCH=True，且与备份 `BYTE_EQUAL=True` |
| 4 `metadata --offline --no-deps` | `s1a_meta5` **EXIT=0**（23:36:55.07 → 23:36:55.19），err 0 B，out **32,238 B** | 32,238 B | 一致 |

**回退方式（可复算）**：两处改动分别是**纯追加 213 B / 11 行**与**单点插入 17 B**，因此以「截断到原长度 8,804 B」和「删除字节偏移 4756 处的 17 B（内容实测为 `#[derive(Debug)]` + LF）」实现逆向，并以 sha 逐字节确认。回退后关键词自检：目标 manifest 中 `dev-dependencies` = **不出现**；`bvpxtend.rs` 中 `#[derive(Debug)]` = **不出现**（两者原本都不存在）。

**Leader 要求原样写入报告的一句（不替他表态）**：

> 若将来要恢复单测能力，必须破二选一 —— 要么**联网一次**让 optional 依赖进索引，要么接受该 crate 不能作为 workspace 成员。两者都是**项目级决策，不是工程细节**，已上报用户。

**本轮结单口径**：`TL-RUNTIME-TEST-TARGET-COMPILE` 落 **(C)：结构性不可编**，交付 S1a / S1b 全部诊断。`runmat-runtime` 的测试证据缺口由该结构事实承接 —— 320 条错误既不得写成「测试已通过」，也不得写成「已修」，只能以 exe 行为取证。`S1b`（加 `runmat-accelerate` dev-dep）**未执行**：其前提（S1a 能让该 test target 编译）已不成立，执行它只会重复同一结构拒绝。