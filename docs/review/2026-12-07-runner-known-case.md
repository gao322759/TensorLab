# runner 用例级 known（KNOWN-CASE）落地报告

> **superseded 注记（2026-12-07 18:5x 追加，正文不改写）**：本文第 7 行的尺子 sha **`DDE14800…9775E8` 已过期**——runner 于 2026-12-07 18:4x 按用户裁决 A 加了 `matlab:false` 短路，现行 = **`97640FDA208B8F3C4CB9941DB77EBD8498D37121F74D87E9B3943BC594ED41B1`（51,451 B / 964 行 口径 B）**。本文所有行号按旧 sha 有效；**引用现行 runner 行号或做结论时必须改用新 sha 重测**。唯一权威登记：`docs/testing/artifact-freeze.md §6.8`。

- 日期：2026-12-07
- 负责人：toolbox-lead（L7 工具箱与对标）
- 任务：`TL-RUNNER-CASE-KNOWN`（用户 2026-12-07 14:13 裁 **选项 2**；Leader 2026-12-07 15:29 追加三问 + 顺序约束）
- 被测二进制（全部实测同一颗）：`target/artifacts/tensorlab-k44-e274fd2d-20261207-112909.exe`，181,098,496 B，SHA-256 `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12`
- 尺子（改后）：`tests/toolbox_compare.mjs`，SHA-256 **`DDE14800DEB2D4A6F6C0BCC6C8AE61AB233189295045D672164B9A52759775E8`**（引用行号一律写「sha 前 8 位 + 行号」）

---

## 1 改了什么（只改尺子与文档，不动实现/用例数值/tol）

| 位置（sha `DDE14800` + 行号） | 改动 |
|---|---|
| `~:210-230`（`caseList` 构造） | 新增 `knownCase: (fn.known && fn.known[id]) \|\| null`，把用例文件里的 `known` 声明挂到用例上 |
| `~:246-330`（新增段「用例级 known 的 fail-closed 校验」） | 白名单常量 `KNOWN_CASE_WHITELIST`（K53 三条 / K54 一条）、`docs/gaps.md` 引用存在性校验、模糊 reason 拦截、声明级错误收集、全量运行白名单完整性检查 |
| `~:700`（判定链首） | `c.knownInvalid` ⇒ **verdict = FAIL**（fail-closed，先于超时/崩溃判定，防止被任何桶吸收） |
| `~:744`（数值比较分支内） | 数值差照算，`c.knownCase` ⇒ **verdict = KNOWN-CASE**，`detail` 携带 `实测差异 …`（不得因归类丢失数值证据） |
| `~:770`（计数/报告） | 八桶（新增 `KNOWN-CASE`）、**桶核算式**、判定口径表新增行、分类汇总新增列、**KNOWN-CASE 登记表**、`KNOWN 声明错误` 段 |
| `~:930`（退出码） | 声明级错误 ⇒ `console.error('KNOWN-DECL-ERROR: …')` + **exit 3**（不可判定），`results.json` / 报告照常落盘 |

**未改**：tol、`Number()` 解析、比对逻辑、`:609-613` 机制级 KNOWN 路径、`:613-623` abnormal 分支行为、任何 `.m` 实现、任何用例数值、任何 `matlab` 标志。

---

## 2 Leader 三问的答案（闸 2 / 闸 3 的语义定义）

1. **退出码**：PASS ⇒ `0`；有 FAIL/CRASH ⇒ `1`；**known 声明级错误 ⇒ `3`（不可判定）**。实测：负例运行 `exit=3`（`target/toolbox-tests/negctl23c.log`，PowerShell `$LASTEXITCODE`）。正常运行（14 例、4 条 KNOWN-CASE）`exit=0`。
2. **是否仍写 `results.json`**：**写**。声明错误**不再 `abort`**（原来的 `abort` 会把「可判定的 FAIL」变成「不可判定的缺失」，正是 Leader 点出的洗白形态）。现在报告与 `results.json` 照常落盘，stdout 打 `KNOWN-DECL-ERROR:` 可机读标识，退出码 3 提示「跑了、有产物、结论不可判定」。
3. **raw 落哪个目录**：与既有归档一致，全在 `target/toolbox-tests/`：`last-run-<stamp>.log`（子进程原始输出）、`run-trace-<stamp>.jsonl` / `run-trace-functions-<stamp>.json`（逐函数 exit/elapsed）、`results.json`（逐例 verdict/detail）、报告 `docs/testing/toolbox-report.md`。本轮负例与复跑的 stdout 另存 `target/toolbox-tests/negctl*.log`、`preknown-run.log`、`postknown-run.log`。

**白名单违规的处置（闸 2）**：该用例**记 FAIL**（可判定，不静默转 SKIP/KNOWN）**并**打 `KNOWN-DECL-ERROR` + 退出码 3（需人裁）。两个信号同时给，既不失可判定性，也不让违规静默通过。

---

## 3 负对照原文（三组，按 Leader 顺序：先真实 known，再负例）

### 3.0 真实 known 运行（先跑这条，检查输出侧无 `U+FFFD`）

```
node tests/toolbox_compare.mjs --only-fn ss2zp,tf2zp --tensorlab <冻结 exe>
[1/2] 15:43:46 tensorlab ss2zp ... done 2.5s/140s
[2/2] 15:43:48 tensorlab tf2zp ... done 2.4s/140s
> MATLAB R2026a (14 cases)

8 passed, 0 failed, 0 timeout, 0 crash, 2 warn, 0 known, 4 known-case, 0 skipped
```

输出侧字符扫描（Leader 15:29 明确「依据必须是现文本干净，不能是没执行过」）：

| 文件 | `U+FFFD` | `NUL` |
|---|---:|---:|
| `target/toolbox-tests/results.json`（本轮 14 例） | 0 | 0 |
| `docs/testing/toolbox-report.md`（本轮报告） | 0 | 0 |
| `target/toolbox-tests/postknown-run.log` | 0 | 0（注：PowerShell `*>` 重定向原为 UTF-16LE，已转 UTF-8 后扫描；转换前扫描到的 10 个 FFFD / 413 个 NUL 是**采集编码伪影**，不是 runner 输出） |

**采集侧伪影判别方法（Leader 2026-12-07 15:47 要求写清）**：PowerShell 的 `*>` / `>` 重定向默认把子进程 stdout 写成 **UTF-16LE**。若把它当 UTF-8 解码，会出现「**0x00 与可见字符交替**」的字节形态并被解成替换符 ⇒ 扫描器会同时报出成百个 `NUL` 与若干 `U+FFFD`。判别特征：NUL 数量与文件长度成正比且**与可见字符交错**，FFFD 数量远小于 NUL 数量级。这属于**采集侧（我的重定向）伪影**，**不是 runner 输出被污染**。

- `target/toolbox-tests/postknown-run.log` **标为 discarded：不可作为输出侧证据**（原始字节为 UTF-16LE，转码件仅用于人读；若将来需要输出侧证据，须**重新采集一次干净的 UTF-8 stdout**，不得引用本文件）。
- **结论只按这一句读**：现文本 `target/toolbox-tests/results.json` 与 `docs/testing/toolbox-report.md` 的 `U+FFFD`=0、`NUL`=0。**不要**把它读成「日志也已核干净」——日志那一项是被转码掩盖过的，已判 discarded。

### 3.1 负例①：gap 编号在 `docs/gaps.md` 中不存在 ⇒ 必须 FAIL + 点名

临时用例（`tests/toolbox_cases/_zk_negctl.json`，跑完即删）声明 `ss2zp-normal-1` → `{ "gap": "K999" }`：

```
node tests/toolbox_compare.mjs --category _zk_negctl --no-matlab --tensorlab <冻结 exe>
0 passed, 1 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped

stderr: KNOWN-DECL-ERROR: known 白名单违规：用例 `ss2zp-normal-1` 的 gap `K999` 不在已批准白名单内（白名单：K53/K54）
        本轮结论不可判定（known 声明错误 1 条）：报告与 results.json 已照常落盘，修声明后重跑。
```

verdict 原文（`results.json`）：`ss2zp-normal-1 | FAIL | known 引用非法（fail-closed，配置错误不是缺陷分类）：gap `K999` 在 docs/gaps.md 中不存在或编号格式非法；gap `K999` 不在已批准白名单内（白名单：K53/K54）`。

### 3.2 负例②：给未批准用例加 known ⇒ 必须报错并判 FAIL

声明 `ss2zp-normal-1` → `{ "gap": "K53" }`（K53 白名单只有 `ss2zp-normal-3` / `tf2zp-normal-1` / `tf2zp-normal-3`）：

```
0 passed, 2 failed, ... exit=3
stderr: KNOWN-DECL-ERROR: known 白名单违规：用例 `ss2zp-normal-1` 不在 gap K53 的已批准清单内（新增 known 须先经用户裁决）
verdict: ss2zp-normal-1 | FAIL | known 引用非法（fail-closed，配置错误不是缺陷分类）：用例 ss2zp-normal-1 不在 gap K53 的已批准清单内（已批准：ss2zp-normal-3, tf2zp-normal-1, tf2zp-normal-3）
```

### 3.3 负例③：reason 为模糊词 ⇒ 必须判 FAIL

声明 `tf2zp-normal-1`（在白名单内）但 `reason: "待查"`：

```
verdict: tf2zp-normal-1 | FAIL | known 引用非法（fail-closed，配置错误不是缺陷分类）：reason 含模糊词（禁「待查/待定/TODO」一类）：待查
```

> 该条**不**触发 `KNOWN-DECL-ERROR`（属于可判定的单例配置错误，不需人裁），只判 FAIL —— 与负例②的「白名单违规需人裁」区分开。

---

## 4 前后两版判定逐条对照（同一批数据，旧/新 runner 各跑一次）

旧 runner = `target/toolbox-tests/toolbox_compare.pre-known.mjs`（SHA `700ECEE599C084B98422F8E03CCDC5A8B101AA9165D711604C53A4B6176CA89A`，改前副本），跑 `--only-fn ss2zp,tf2zp`；新 runner 同参数同二进制再跑一次。

**桶对照**：旧 `PASS 8 / FAIL 4 / WARN 2`（14）；新 `PASS 8 / KNOWN-CASE 4 / WARN 2`（14）。

| 用例 | 旧 | 新 | 变化 |
|---|---|---|---|
| `ss2zp-normal-1` | PASS | PASS | 不变 |
| `ss2zp-normal-2` | PASS | PASS | 不变 |
| `ss2zp-normal-3` | FAIL | **KNOWN-CASE** | **变化** |
| `ss2zp-boundary-4` | PASS | PASS | 不变 |
| `ss2zp-boundary-5` | PASS | PASS | 不变 |
| `ss2zp-abnormal-6` | PASS | PASS | 不变 |
| `ss2zp-abnormal-7` | WARN | WARN | 不变 |
| `tf2zp-normal-1` | FAIL | **KNOWN-CASE** | **变化** |
| `tf2zp-normal-2` | PASS | PASS | 不变 |
| `tf2zp-normal-3` | FAIL | **KNOWN-CASE** | **变化** |
| `tf2zp-boundary-4` | PASS | PASS | 不变 |
| `tf2zp-boundary-5` | FAIL | **KNOWN-CASE** | **变化** |
| `tf2zp-abnormal-6` | PASS | PASS | 不变 |
| `tf2zp-abnormal-7` | WARN | WARN | 不变 |

**结论**：14 例中**仅这 4 条**（K53 三条 + K54 一条）归类变化，其余 10 条逐条判定完全相同；无新增 FAIL、无被吞的差异。机器可读 diff：`target/toolbox-tests/known-case-diff.json`（`changed count = 4`，`missing = []`）。

**KNOWN-CASE 的 detail 必须同时可见差异数值**（负例③）：

```
ss2zp-normal-3  | known-case K53：…；实测差异 p: abs=1.000e+0 rel=5.000e-1（超出 tol，按已裁定差异归类）
tf2zp-normal-3  | known-case K53：…；实测差异 p: abs=2.000e+0 rel=6.667e-1（超出 tol，按已裁定差异归类）
tf2zp-boundary-5| known-case K54：…；实测差异 p: abs=6.578e-6 rel=6.578e-6（超出 tol，按已裁定差异归类）
```

---

## 5 八桶核算（桶相加 = 分母）

本轮（`--only-fn ss2zp,tf2zp`，14 例）报告原文：

```
**桶核算式（八桶）：** PASS 8 + FAIL 0 + WARN 2 + KNOWN 0 + KNOWN-CASE 4 + SKIP 0 + TIMEOUT 0 + CRASH 0 = **14**；分母（本轮用例数）= **14** ⇒ 相等 ✅
```

> **KNOWN-CASE 不计入 PASS**，报告里同时印这条口径；单写「0 FAIL」不构成通过结论。

---

## 6 声明与白名单（当前状态）

| gap | 允许的用例 id | reason 摘要 |
|---|---|---|
| K53 | `ss2zp-normal-3` / `tf2zp-normal-1` / `tf2zp-normal-3` | 极点集合相同、仅顺序不同（排序后逐元素差 0），用户裁决 C＝不可对齐 |
| K54 | `tf2zp-boundary-5` | 三重根 `(s+1)^3`，ML 自身舍入偏差 6.578e-6≈1.09×eps^(1/3)，单列不与 K53 合并 |

落地位置：`tests/toolbox_cases/control.json`（`ss2zp`、`tf2zp` 两组各加 `known` 映射，同时把原 note 里「仍为 FAIL，转 KNOWN 需用户批」改成已落地口径）。

---

## 7 文档同步

- `docs/testing/toolbox-testing-guide.md`：判定口径表新增 `KNOWN-CASE` 行；新增「KNOWN-CASE 的含义与边界」一节（是什么/不回答什么/谁能用/fail-closed 三道闸/禁止事项）+「引用行号必须写 sha 前 8 位」规则。
- `docs/gaps.md` `K-RUNNER-KNOWN` 行：从「待落定」改为**已落地回填**（声明形式、三道闸、退出码语义、白名单、八桶核算）。
- 报告模板由 runner 生成，已含八桶 + 核算式 + KNOWN-CASE 登记表。

## 8 证据文件（`target/toolbox-tests/`）

| 文件 | 内容 |
|---|---|
| `results.pre-known.json` | 旧 runner 同批 14 例结果 |
| `results.json` | 新 runner 同批 14 例结果（当前断面） |
| `known-case-diff.json` | 逐条 diff（机器可读） |
| `toolbox-report.pre-known.md` | 旧 runner 报告 |
| `docs/testing/toolbox-report.md` | 新 runner 报告（含八桶核算式 + 登记表） |
| `preknown-run.log` / `postknown-run.log` | 两次运行的 stdout（已转 UTF-8） |
| `negctl1.log` / `negctl1.log.err` | 负例① 原文 |
| `negctl23.log` / `negctl23.log.err` / `negctl23c.log` | 负例②③ 原文 + `exit=3` |
| `toolbox_compare.pre-known.mjs` | 改前尺子副本（SHA `700ECEE5…CA89A`） |
| `results.gapreg-150645.bak.json` / `toolbox-report.gapreg-150645.bak.md` | `TL-GAP-REG-GLOBALOPT` 那次 15:06 断面的备份（防被新运行覆盖） |

## 9 遗留与提醒

1. 本轮是**子集运行**（2 个函数 14 例），**不代表全量口径**；全量权威口径仍等 `TL-FULL-FROZEN-RERUN`（它现在只差 KNOWN 这一张单，已解锁条件之一已满足）。
2. `docs/testing/toolbox-report.md` 现为「本单验证运行」的 14 例子集报告；15:06 那份 23 例子集报告已备份为 `target/toolbox-tests/toolbox-report.gapreg-150645.bak.md`。
3. 临时负对照用例文件 `tests/toolbox_cases/_zk_negctl.json` 与临时旧 runner 副本 `tests/_cmp_preknown.mjs` **已删除**（证据留在日志里）；`toolbox_compare.pre-known.mjs` 保留在 `target/`（`cargo clean` 会清掉，需要时用 git 取改前版本）。
4. 退出码语义（0/1/3）已与 `docs/testing/gates-semantics.md` 的 PASS/FAIL/INCONCLUSIVE 对齐；若门禁侧要独立判别，grep `KNOWN-DECL-ERROR:` 即可。
