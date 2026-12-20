# `runmat-runtime` test target 编译失败 —— S0 只读诊断（未跑 cargo、未改一行源码）

> 作者：numeric-core-lead　时间：2026-12-08 23:1x
> 任务：`TL-RUNTIME-TEST-TARGET-COMPILE`（r3）。本文件只做 S0（grep / 读 manifest），S1 清单在 §7，等 Leader 放行才动手。
> 数字口径：一律 **锚定行首** `(?m)^error\[(E\d{4})\]`，合计 **320 = `error[` 计数**（自洽分区）。日志 `unittest_v3.err.log` = 177,948 B / 22:48:45.409 / LF 3,407 / sha256 `C56EA40C01E18A82255AD2A52FA5917EC964439AF2A0F7E45636F2F1DC6F6746`。

## 1. 一句话结论

320 条错误**不是散布在十几个独立缺陷上**，而是**同一个前提缺失**引起的连锁：`runmat-runtime` 的清单里**没有 `[dev-dependencies]` 段**，而它的 lib-test 目标里的代码引用了 4 个只可能来自 dev-dependencies 的 crate（`runmat_accelerate` / `tempfile` / `async_trait` / `axum`）。其中 `runmat_accelerate` 的缺失还顺带把 `#[async_trait(?Send)]` 变成失效属性，进而制造了 101 条 `E0195`。

## 2. 四个缺失 crate 与站点数（全部实测）

| 缺失 crate | 报错形态 | 站点数 | 站点集中点 |
|---|---|---:|---|
| `runmat_accelerate` | `E0433` ×176 + `E0432` ×1 | **177** | `io\data\mod.rs` 18、`io\mat\save.rs` 17、`array\shape\shiftdim.rs` 9、`math\signal\conv2.rs` 8、`conv.rs` 8、`common\test_support.rs` 8、`math\linalg\ops\cross.rs` 8 … 共 **45 个文件** |
| `tempfile` | `E0432` ×28 | **28** | `io\data\mod.rs`、`io\hdf5.rs`、`fea\*`、`geometry\*` 等（用法几乎都是 `tempfile::tempdir()`） |
| `async_trait` | `E0432` ×5 + **引发 `E0195` ×101** | **5 + 101** | `E0195` 落在 6 个文件：`io\data\mod.rs`(32)、`repl_fs\uigetfile.rs`(14)、`uiputfile.rs`(14)、`io\filetext\fclose.rs`(14)、`uigetdir.rs`(14)、`table\tests.rs`(13) |
| `axum` | `E0432` ×1 | **1** | 单站点 |

`E0432` 的 35 条按头部文本分组（实测）：`unresolved import \`tempfile\`` ×28、`unresolved import \`async_trait\`` ×5、`unresolved import \`axum\`` ×1、`unresolved import \`runmat_accelerate\`` ×1（`common\residency.rs:124`）。

## 3. 机制：为什么 `async_trait` 缺失会长出 101 条 `E0195`

- 6 个报 `E0195` 的文件里，每个 `impl FsProvider for …` **都写对了** `#[async_trait(?Send)]`（`io\data\mod.rs:4239`、`:4444`、`repl_fs\uigetdir.rs:311`、`uigetfile.rs:521`、`uiputfile.rs:435`、`table\tests.rs`）。
- 但 `use async_trait::async_trait;`（如 `io\data\mod.rs:3695`）本身是 `E0432` —— 属性宏没解析成功，属性**空转**，`impl` 里就变成了普通 `async fn`，于是与 `runmat-filesystem\src\lib.rs:366` 那个 `#[async_trait(?Send)] pub trait FsProvider` 宏展开后的签名对不上 ⇒ rustc 报「lifetimes do not match method in trait」（E0195）。
- 证据对照：`runmat-filesystem\Cargo.toml:33` 有 `[dependencies.async-trait]`（所以 trait 侧宏是正常的），而 `runmat-runtime\Cargo.toml` **没有 async-trait**（grep 0 命中）⇒ 只有 impl 侧空转。
- ⇒ **这 101 条不是"测试代码签名过期"**，是"属性宏缺失导致的假签名"。补上 dev-dep 后应整体消失（**待重编复测**，不许现在当结论用）。

## 4. `runmat_accelerate` 的三条只读事实（决定 R2 怎么落地）

1. **能力在树里存在**：`third_party\runmat\runmat-accelerate\src` 中 `InProcessProvider` ×49、`ensure_residency_hooks` ×9、`fusion_residency` ×7、`initialize_acceleration_provider` ×5、`prepare_builtin_args` ×4。
2. **`runmat-accelerate-api` 没有等价物**（实测 0 命中）：`simple_provider` 0、`register_inprocess_provider` 0、`reset_inprocess_rng` 0、`backend::wgpu` 0；api crate 里只有 `AccelProvider`（169 处）这类 **trait 层**东西 ⇒ **"测试侧引用过期、改成 api 即可"这条路走不通**，rustc 在 `residency.rs:124` 提示的 `runmat_accelerate_api::simple_provider` 是**假线索**（该路径在 api 里不存在）。
3. **上游意图可核**：`runmat-runtime\Cargo.toml.orig:136` 原文写着 `# Enable WGPU-backed tests (tests enable runmat-accelerate's feature through dev-dependencies)` ⇒ 作者写这批测试时，`runmat-accelerate` 是通过 **dev-dependencies** 引入的。
4. **本树确实没有这一段**：`runmat-runtime\Cargo.toml`（8,804 B / **mtime 2026-11-25 10:00:31**，唯一非模板时间戳的那份）全文无 `[dev-dependencies]`；工作区 `Cargo.lock` 的 `runmat-runtime` 条目（L5770 起）列出的依赖里**也没有** `tempfile` / `axum` / `async-trait` / `runmat-accelerate`。

⇒ 因此本单的定性必须改：**不是"测试侧引用的能力已不存在"，而是"清单缺了 dev-dependencies 整段"**。这个区别直接决定 R2：能力存在、只是没被声明。

## 5. 若要把 `runmat-accelerate` 声明成 dev-dep，有一个必须先验证的硬约束

`third_party\runmat\runmat-accelerate\Cargo.toml:214` 有 `[dependencies.runmat-runtime]` ⇒ 反向依赖已经存在。把它加成 `runmat-runtime` 的 dev-dependency 会形成 **dev-dep 环**。cargo 对"仅由 dev-dependency 构成的环"是否放行，**必须实测确认（需要跑一次 cargo，属窗口动作）**，不能凭记忆断言。若不放行，本单目标就只能部分达成（见 §7 的 C 分支）。

## 6. 依赖可得性（离线安装面）

| crate | 工作区 `Cargo.lock` | 本地 registry cache | 备注 |
|---|---|---|---|
| `async-trait` | **已有**（`0.1.92`，L360） | — | 直接复用，零新增依赖 |
| `tempfile` | 无 | **`tempfile-3.23.0.crate`** | 与 Leader R1 要求对齐（3.23.0） |
| `axum` | 无 | **`axum-0.8.9.crate`** + `axum-core-0.5.6.crate` | 仅 1 站点 |
| `runmat-accelerate` | 无（树内 path crate） | — | 见 §5 环风险 |

## 7. S1 修正清单（**待 Leader 放行**，现在一行没改）

| # | 分类 | 动作 | 预期消除 | 风险 |
|---|---|---|---:|---|
| A | **清单缺失**（非真错、非引用过期） | 加 `[dev-dependencies] async-trait = "0.1"`（复用 lock 中 0.1.92，不新增依赖） | `E0432`×5 + `E0195`×101 | 无新增外部依赖 |
| B | **清单缺失** | 加 `[dev-dependencies] tempfile = "3"`（3.23.0，与 R1 对齐） | `E0432`×28 | `Cargo.lock` 会变，须贴前后 diff |
| C | **清单缺失** | 加 `[dev-dependencies] axum = "0.8"`（0.8.9） | `E0432`×1 | 仅 1 站点，也可单独评估该测试是否值得保留（不删测试，只评估） |
| D | **清单缺失 + 环风险** | `runmat-accelerate` 作 dev-dep：**需你先裁决**（§5 的环必须实测） | `E0433`×176 + `E0432`×1 | 编译量显著上升；若 cargo 拒绝环，则本单只能部分达成，剩余 177 条单列"dev-dependencies 缺失·待决策" |
| E | **真错（局部）** | `bvpxtend.rs:421` 的 `E0277`：`SolutionData` 缺 `Debug`，最小修法 `#[derive(Debug)]`（rustc 自己给的 help 就是这句） | `E0277`×1 | 该文件 mtime 是 **2026-11-26 13:39:11**（本树内被改过，见 §8），与其余模板时间戳文件不同，必须单独说明 |
| F | **疑似连带** | `plotting\core\context.rs:160/182` 的 `E0599`×4 / `E0308`×1（`adapter.get_info()` on `!`、`Arc<!>`）：`!` 型通常是上游错误造成的类型推断回退 | 预计随 A~D 消失 | **必须重编复测**才能确认；不复测不许写"已解决" |

## 8. 「这批失败是何时引入的」——结论：**不可判**（但给出可核事实）

- 无 git CLI，`third_party\runmat` 不在版本控制下 ⇒ 没有历史、没有逐行 diff。
- 可核的 mtime 事实（**全部实测**）：

| 文件 | bytes | mtime | 说明 |
|---|---:|---|---|
| `runmat-runtime\Cargo.toml`（规范化清单） | 8,804 | **2026-11-25 10:00:31** | 全树里唯一带真实 2026 时间戳的清单，疑为 vendoring 时重生成 |
| `runmat-runtime\Cargo.toml.orig` | 5,389 | 2006-07-24 09:21:28 | 模板时间戳；L136 有 dev-dependencies 的注释 |
| `runmat-accelerate\Cargo.toml` | 5,550 | 2006-07-24 09:21:28 | 模板时间戳 |
| `Cargo.lock` | 214,525 | **2026-12-03 22:23:03** | lock 里 runmat-runtime 条目无那 4 个 crate |
| `builtins\common\test_support.rs` | 16,063 | 2006-07-24 09:21:28 | 失败站点所在，模板时间戳 |
| `builtins\strings\text_analytics\encode.rs` | 35,996 | 2006-07-24 09:21:28 | 同上 |
| `builtins\io\data\mod.rs` | 207,608 | 2006-07-24 09:21:28 | 同上 |
| `builtins\io\mat\save.rs` | 68,735 | 2006-07-24 09:21:28 | 同上 |
| `builtins\table\tests.rs` | 172,382 | 2006-07-24 09:21:28 | 同上 |
| `builtins\plotting\core\context.rs` | 6,872 | 2006-07-24 09:21:28 | 同上 |
| **`builtins\math\bvp\bvpxtend.rs`** | 14,051 | **2026-11-26 13:39:11** | **唯一非模板时间戳**，且正是 `E0277` 站点所在 |

- 因此：绝大多数失败站点的源文件带的是 vendoring 模板时间戳（无法由此判时间）；`bvpxtend.rs` 这一条**明确在本树内被改过（2026-11-26）**，它的 `E0277` 必须按"可能是本批引入"对待，**不许**归到"预存在"。
- 缺什么才能判：上游 `runmat` 仓的对应 tag/commit（`0.6.2`）或一份带 `[dev-dependencies]` 的原始 manifest；本机两者都没有。
- **明确不做的推论**：不拿"错误站点不在 `math\optim`"当作"不是本批引入"的证明——那只是分布事实。

## 9. 本文件没做的事（边界声明）

- **没有跑任何 cargo**（窗口归 app-ide）；**没有改任何源码或清单**；没有 `cargo clean`；没有对 `target\` 取指纹。
