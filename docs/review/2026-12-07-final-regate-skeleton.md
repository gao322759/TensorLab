# `TL-FINAL-REGATE` 报告骨架（结构 + 待填清单）

> 建立：2026-12-07 13:5x（platform-eng-lead）｜ 状态：**骨架已搭好，数据待 `TL-FULL-FROZEN-RERUN` 解锁后灌入**
> 执行动作见 `docs/review/2026-12-07-frozen-rerun-runbook.md`（Runbook）；本文只管**报告长什么样、每格填什么、证据放哪**。
> 硬规则：**本骨架里所有 `<…>` 占位符，未填 = 该节不合格**；不得留着占位符就交。

## A. 文件级 diff 清单

**生成命令（先跑，再贴结果，不手抄）**：

```powershell
$git='D:\Program Files\Git\cmd\git.exe'; $ROOT='F:\软件开发\TensorLab'
& $git -C $ROOT status --porcelain=v1 | Sort-Object | Set-Content "$ROOT\docs\review\2026-12-07-regate-diff.txt" -Encoding UTF8
& $git -C $ROOT diff --stat | Set-Content "$ROOT\docs\review\2026-12-07-regate-diffstat.txt" -Encoding UTF8
```

| # | 路径 | 状态（M/A/D/?） | 层 / 域 | 关联项（K44/K47/P7/PRINTF-G/L8/…） | 归口 | 证据（报告或 raw 段落） |
|---|---|---|---|---|---|---|
| 1 | `<path>` | `<M>` | `<L0-L2 / L3-L5 / L7 / L8 / docs / tools>` | `<…>` | `<numeric-core-lead / runtime-lead / toolbox-lead / app-ide-lead / platform-eng-lead / viz-lead>` | `<docs/review/… §…>` |

**填表约束**：

1. **按层分行，不按时间分行**（时间排序看不出跨层影响）。
2. `tools/`、`docs/` 下的改动也要列——它们会改变"门禁行为"或"口径"，属于**被测面的一部分**（本轮就有先例：`tools/gates.ps1` 改了判定语义）。
3. **只列 `git status` 里真实存在的条目**；`target/`、`.tmp/`、`.probe/` 一律排除（构建产物与过程物不是改动面）。
4. stat 数字只作参考，不作通过证据。

## B. 逐项复跑表（每行 = 一条可裁决的结论）

| # | 项 | 裁决问题（一句话） | 复跑动作 | 真值来源 | 结果 | 结论（PASS / FAIL / INCONCLUSIVE / known-difference） |
|---|---|---|---|---|---|---|
| B1 | **K44 arity** | 21 条 arity 用例是否全部与 MATLAB 一致 | `node tests/toolbox_compare.mjs --only-fn <fn…>` 或全量 compare 后按 fn 过滤 | MATLAB R2026a | `<待填>` | `<待填>` |
| B2 | **21 条非 arity 输入校验缺口** | 清单是否只作"缺口登记"、**未被当作 K44 分母** | 只读核对 `docs/review/2026-12-07-k44-refetch-current.md` §5.1 与 `gaps.md` | — | `<待填>` | `<待填>`（预期：口径正确，非"通过"） |
| B3 | **K47** | `<一句话>` | `<命令>` | `<…>` | `<待填>` | `<待填>` |
| B4 | **K48（`roots` 三次 / Cardano）** | 残差与分派是否达标；`known-difference` 是否被误当 FAIL | 真 exe 探针 `.tmp/k48/*.m`（`exe run <script>`） | MATLAB + 手算残差 | `<待填>` | `<待填>` |
| B5 | **K50（`convn` shape 白名单）** | `convn(a,b,'bad')` 是否报错且 identifier/message 与 R2026a **逐字一致** | 真 exe `run` 探针 | R2026a 原文 | `<待填>` | `<待填>`（注意：**不许"修正"MATLAB 自相矛盾的 identifier**） |
| B6 | **P7（runtime 回显守卫 / no-fake-echo）** | 失败是否 `None`、成功 `Some`、分号抑制 `None` | `cargo test -p tl-kernel --test no_fake_echo_semantics`（6 例） | 断言语义 | `<待填>` | `<待填>` |
| B7 | **PRINTF-G（`fprintf('%d',1+2i)`）** | 是否不再报 `expected numeric argument, got Complex` | `.tmp/runbook/probe_printf.m`（`exe run`） | 行为 | `<待填>`（截至 13:5x：**三颗 exe 全报错**） | `<待填>`（当前应为 FAIL/未修） |
| B8 | **L8（REPL/管道 exit code）** | 失败命令的进程退出码是否非 0 | 真 exe + 失败脚本，读 `$LASTEXITCODE` | 期望非 0 | `<待填>` | `<待填>` |
| B9 | **`asserts` 门禁** | 断言是否仍处"绕开形态"，恢复是否会掩盖缺陷 | `-Stage asserts -Exe <固化副本>` | 台账三态 + 探针 | `<待填>` | `<待填>` |
| B10 | **极点顺序 4 条** | 是否登记为 `known-difference` + 批准人 | 只读核对 `artifact-freeze.md` §6.5 | 用户裁决 C | `<待填>` | `<待填>` |
| B11 | **`freqs-abnormal-6`** | 分类是否已获批（未获批 ⇒ 保持现状，不动文件） | 只读核对 | 用户待批 | `<待填>` | `<待填>` |
| B12 | **`kalman-normal-3`** | 是否仍"未定性"（不进任何计数） | 只读核对 | — | `<待填>` | `<待填>` |
| B13 | **`kaiserord abnormal-8`** | 是否作附录上报用户（非门禁项） | 只读核对 | 用户 | `<待填>` | `<待填>` |

> **追加行规则**：任何在 REGATE 期间新暴露的问题，加一行并在"裁决问题"里写清"新发现"，不许塞进已有行里混着算。

## C. 门禁矩阵（stage × 档 × 期望）

| stage | 档 | 命令要点 | 期望判定 | 实际（RUN_ID） | 备注 |
|---|---|---|---|---|---|
| preflight | — | 只读 | 回显 HEAD/未提交/工具链路径 | `<待填>` | 不许省略 |
| deps | — | 只读 | `INFO`（不判通过） | `<待填>` | 缺失项计数一并贴 |
| fmt | — | `cargo fmt --check` | `PASS`/`FAIL` | `<待填>` | 只碰 rustfmt，不构建 |
| check | — | `cargo check` | `PASS`/`FAIL` | `<待填>` | 看 `BUILD-GATE-BLOCKED` |
| layers | — | `cargo xtask layers` | `PASS`/`FAIL` | `<待填>` | |
| test | `<默认 / -Jobs 1 / -ExcludeDesktop>` | `cargo test` | `PASS`/`FAIL` | `<待填>` | 排除桌面须写"排除 ≠ 通过" |
| asserts | 必传 `-Exe` | 台账三态 + 探针 | `PASS`/`FAIL`/`INCONCLUSIVE` | `<待填>` | 缺 `-Exe` ⇒ rc=2（`EXE-REQUIRED`） |
| compare | **A：`--no-matlab`** | 先 `cargo build -p tl-cli` | `PASS`/`FAIL` | `<待填>` | 分母 = TensorLab 侧 |
| compare | **B：真 MATLAB** | 同上，`-NoMatlab:$false` | `PASS`/`FAIL` | `<待填>` | 分母含真值对拍；**不与 A 合并** |
| gui | — | `gui_smoke.mjs` | `PASS`/`FAIL`/`SKIP` | `<待填>` | SKIP ⇒ 整体 INC |

**结论行（照抄模板，不许改）**：

> **`0 FAIL` 只有在 `PASS ≥ 1` 且 `SKIP = 0` 且 `INCONCLUSIVE = 0` 时才算通过；否则为 `INCONCLUSIVE`（rc=3）。单独写"0 FAIL"不构成通过结论。**

## D. 证据存放位置

| 证据 | 路径 | 谁产出 |
|---|---|---|
| 门禁 raw（全部 stage，累计） | `docs/review/2026-12-07-full-frozen-rerun-raw.md` | `platform-eng-lead` |
| 冻结清单 PRE / POST | `docs/review/2026-12-07-frozen-manifest-PRE.txt` / `-POST.txt` | `platform-eng-lead` |
| 改动面清单 | `docs/review/2026-12-07-regate-diff.txt` / `-diffstat.txt` | `platform-eng-lead` |
| 各层复跑原文 | `docs/review/<层>-<项>.md`（一项目一文件） | 归口负责人 |
| 探针脚本 | `.tmp/runbook/`、`.tmp/k48/` 等（过程物，报告内引用原文） | 各自 |

**禁止**：把 `target/` 下任何路径当证据；把 `target\debug\tensorlab.exe` 写进可粘块（活体会被覆盖）；用聊天记录/截图替代 raw。

## E. 待填清单（REGATE 收口自检，逐项打勾）

- [ ] §A 表格行数 = `git status` 条目数（排除 `target/` `.tmp/` `.probe/`）
- [ ] §B 13 行全部有结论，无 `<待填>`
- [ ] §C 每行有 RUN_ID；compare 两档分行、分母分别写明
- [ ] §D 五类证据文件都存在且非空
- [ ] 结论行使用了 §C 的模板原文（含三个限定）
- [ ] 所有 FAIL 都有归口人与下一步（§Runbook §6）
- [ ] 报告首屏有「本报告不构成通过/不构成通过的说明」（若结论是 INCONCLUSIVE）
