# 静态事实基线（生成文件，请勿手改）

> 由 `python3 tools/docs/gen_facts.py` 生成。它是**数字类事实的唯一出处**：
> 其他文档引用数字时应写「见 `docs/facts.md`」，不要各自重写一份。
> 本机工具链**已可用但不在 PATH**：`cargo 1.99.0` / `rustc 1.99.0` 位于 `C:\Users\admin\.cargo\bin`（直接 `cargo` 会 `command not found`，需先 `$env:PATH = "$env:USERPROFILE\.cargo\bin;$env:PATH"`）。凡标 `[需 cargo 实跑]` 的项，**能实跑的要给数字**；仍有未实跑的项须写明「未实跑」而不写死「无工具链」。（2026-12-06 修订：此前「本机无 Rust / Node 工具链」的前提已失效。）

## 一、文档规模

| 事实 | 值 | 类别 | 口径 |
|---|---:|---|---|
| Markdown 总数 | 365 | [静态可得] | `os.walk`（逐目录剪枝），排除 `target/` 与 `.git/`；另排除机器生成日志 `docs/review/P0A-gates-raw.md` |
| 权威文档数 | 84 | [静态可得] | 根 `*.md` + `docs/**` + `packaging|repro|tools|toolbox` 下 `*.md`（含索引自身）；另排除机器生成日志 `docs/review/P0A-gates-raw.md` |
| 衍生副本数 | 281 | [静态可得] | `frozen/` `dist/` `.tmp/` `.agents/`（不含 3.2G 的 `cargo-target/` 构建缓存）`third_party/` |
| └ `frozen/` | 62 | [静态可得] | 同上 |
| └ `dist/` | 8 | [静态可得] | 同上 |
| └ `.tmp/` | 130 | [静态可得] | 同上 |
| └ `.agents/` | 68 | [静态可得] | 同上 |
| └ `third_party/` | 13 | [静态可得] | 同上 |

## 二、Rust 工作区与分层

| 事实 | 值 | 类别 | 口径 |
|---|---:|---|---|
| manifest 数 | 13 | [静态可得] | `crates/`+`apps/` 下 `Cargo.toml`（深度 ≤5，不含 `tools/xtask`） |
| 依赖边数 | 54 | [静态可得] | 各 manifest 的 `dependencies`+`dev-dependencies` 键数（与 `tools/xtask` 同口径） |
| 分层违规数 | 0 | [静态可得] | 复算 `tools/xtask/src/main.rs` 的 5 条规则 |
| L0 外部白名单 | `serde`, `serde_json`, `runmat-value` | [静态可得] | 镜像 `main.rs:27`，**判据以源码为准** |
| `cargo xtask layers` 实跑结论 | **OK：13 manifests / 54 条依赖边 / 退出码 0 / `layering invariants hold`** | [已实跑] | 2026-12-06 `target\debug\xtask.exe layers`（等价 `cargo run -p xtask -- layers`）；工具链在 `C:\Users\admin\.cargo\bin`，不在 PATH |

## 三、代码与测试规模

| 事实 | 值 | 类别 | 口径 |
|---|---:|---|---|
| toolbox `.m` 文件数 | 526 | [静态可得] | `toolbox/**/*.m` |
| toolbox `.m` 总行数 | 29986 | [静态可得] | 逐文件 `splitlines()` 求和 |
| help 主题数 | 9 | [静态可得] | `crates/tl-interpreter/src/lib.rs` 的 `help_topic` match 分支数 |
| demos 数 | 10 | [静态可得] | `demos/*.m`（control_demo.m, fft_demo.m, hello_world.m, image_toolbox.m, matrix_ops.m, optim_demo.m, plot_demo.m, signal_toolbox.m, solve_demo.m, stats_toolbox.m） |
| Rust 测试函数数 | 待实跑 | [需 cargo 实跑] | `grep -rn '#\[test\]' crates apps tools --include=*.rs`（静态 grep 可近似，但 target 数需 `cargo test -- --list`） |
| 测试通过数 / FAIL 数 | 待实跑 | [需 cargo 实跑] | `cargo test --workspace -j 1`，统计 `test result:` 行 |
| toolbox 对拍用例数 | 待实跑 | [需 cargo 实跑] | `node tests/toolbox_compare.mjs --no-matlab` 输出的用例总数 |
| GUI 断言数 | 待实跑 | [需 cargo 实跑] | `node apps/tl-desktop/ui/tests/gui_smoke.mjs` 的 `check(` 通过数 |

## 四、需要实跑才能写入的数字（禁止手填）

| 项 | 应跑命令 | 判据 |
|---|---|---|
| 分层门 | `cargo xtask layers` | 退出码 0 且输出 `layering invariants hold` |
| 格式门 | `cargo fmt --all -- --check` | 退出码 0、无 diff |
| 测试门 | `cargo test --workspace -j 1` | 所有 `test result: ok`，FAIL=0 |
| 对拍门 | `node tests/toolbox_compare.mjs`（无 MATLAB 时加 `--no-matlab`） | FAIL 列全 0；无 MATLAB 时 SKIP 需显式标注 |
| GUI 门 | `node apps/tl-desktop/ui/tests/gui_smoke.mjs --browser <path>` | 退出码 0 |

## 五、权威文档清单（自动生成，供索引核对）

| 路径 | 行数 |
|---|---:|
| `AGENTS.md` | 119 |
| `CHANGELOG.md` | 277 |
| `README.md` | 160 |
| `RUN_REPORT.md` | 518 |
| `SiC-PVT Plan.md` | 294 |
| `docs/README.md` | 171 |
| `docs/architecture.md` | 209 |
| `docs/attribution.md` | 52 |
| `docs/cli.md` | 115 |
| `docs/contributing.md` | 122 |
| `docs/decisions.md` | 264 |
| `docs/development.md` | 252 |
| `docs/facts.md` | 140 |
| `docs/gaps.md` | 123 |
| `docs/host-commands.md` | 119 |
| `docs/jit-benchmarks.md` | 229 |
| `docs/kernel-notes.md` | 152 |
| `docs/kernel-v04-report.md` | 118 |
| `docs/kernel-v05-report.md` | 128 |
| `docs/language-support.md` | 84 |
| `docs/mcp.md` | 138 |
| `docs/parity-base-matlab.md` | 2630 |
| `docs/parity-checklist.md` | 173 |
| `docs/releases/v0.1.md` | 113 |
| `docs/releases/v0.2.1.md` | 97 |
| `docs/releases/v0.2.md` | 97 |
| `docs/releases/v0.3.0.md` | 120 |
| `docs/releasing.md` | 105 |
| `docs/review/2026-12-02-P0B-bc-改动记录.md` | 120 |
| `docs/review/2026-12-02-P0B-改动记录.md` | 124 |
| `docs/review/2026-12-02-P0B2-标注记录.md` | 172 |
| `docs/review/2026-12-02-现状分析与下一步规划.md` | 421 |
| `docs/review/2026-12-03-K13-标注记录.md` | 30 |
| `docs/review/2026-12-03-版本口径冲突.md` | 25 |
| `docs/review/2026-12-03-现状分析与下一步规划-v2.md` | 269 |
| `docs/review/3d-rendering-proposal.md` | 83 |
| `docs/review/P0-A-门禁执行手册.md` | 204 |
| `docs/roadmap.md` | 182 |
| `docs/security.md` | 73 |
| `docs/sickh/knowhow-package-plan.md` | 616 |
| `docs/sicpvt/README.md` | 164 |
| `docs/sicpvt/stage-00-report.md` | 37 |
| `docs/sicpvt/stage-01-report.md` | 51 |
| `docs/sicpvt/stage-02-report.md` | 80 |
| `docs/sicpvt/stage-03-report.md` | 36 |
| `docs/sicpvt/stage-04-report.md` | 38 |
| `docs/sicpvt/stage-05-report.md` | 50 |
| `docs/sicpvt/stage-06-report.md` | 33 |
| `docs/sicpvt/stage-07-report.md` | 91 |
| `docs/sicpvt/stage-08-report.md` | 57 |
| `docs/sicpvt/stage-09-report.md` | 50 |
| `docs/sicpvt/stage-10-1-2-report.md` | 70 |
| `docs/sicpvt/stage-10-3-doping-report.md` | 48 |
| `docs/sicpvt/stage-10-report.md` | 63 |
| `docs/sicpvt/stage-11-report.md` | 54 |
| `docs/sicpvt/stage-11b-wall-report.md` | 56 |
| `docs/sicpvt/stage-12-report.md` | 63 |
| `docs/sicpvt/stage-13-report.md` | 59 |
| `docs/sicpvt/stage-14-report.md` | 50 |
| `docs/sicpvt/stage-15-report.md` | 58 |
| `docs/sicpvt/stage-16-report.md` | 75 |
| `docs/testing/parity-triage.md` | 216 |
| `docs/testing/toolbox-report.md` | 148 |
| `docs/testing/toolbox-testing-guide.md` | 188 |
| `docs/testing.md` | 168 |
| `docs/toolboxes/README.md` | 135 |
| `docs/toolboxes/control.md` | 150 |
| `docs/toolboxes/image.md` | 118 |
| `docs/toolboxes/numerics.md` | 124 |
| `docs/toolboxes/optimization.md` | 106 |
| `docs/toolboxes/sic-dependency-audit.md` | 942 |
| `docs/toolboxes/signal.md` | 111 |
| `docs/toolboxes/statistics-ml.md` | 125 |
| `docs/ui/integration-assessment.md` | 84 |
| `docs/ui/matlab-r2026a-ui-plan.md` | 94 |
| `docs/ui/r2026a-reference/check-report.md` | 100 |
| `docs/ui/r2026a-reference/design-tokens.md` | 219 |
| `docs/ui-desktop.md` | 300 |
| `packaging/README.md` | 79 |
| `plan.md` | 295 |
| `repro/README.md` | 244 |
| `repro/k13-isolation/README.md` | 80 |
| `toolbox/+sicpvt/北方华创 GSD‑300SiC｜8英寸感应PVT 对标基准工况.md` | 73 |
| `tools/agents/README.md` | 323 |
