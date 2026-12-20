# 用例集已批准变更执行登记（`TL-CASES-APPROVED-EDITS`）

- **批准**：用户，2026-12-07 10:26（三处：A kaiserord 7 条迁移 / B `optimget-abnormal-7` 归位 / C `allmargin` 5 条挂 V2.0）
- **执行**：platform-eng-lead，2026-12-07 10:52–11:02
- **冻结登记**：`docs/testing/artifact-freeze.md` §6.2（追加 `24′` 行）+ §6.4（本节摘要）
- **未做**：未改 `tol`、未改断言、未改 runner、未顺手改其他用例、未提交

---

## 0. 一句话结论

| 项 | 结论 | 证据 |
|---|---|---|
| A `kaiserord` | **输入迁移已在工作区完成**（2026-12-06 21:09:53，早于批准），本次为**追认 + 留痕**；本次**未再改 `signal.json`**。跑分 **8 passed / 0 warn**（前后一致） | §1 |
| B `optimget` | `v=optimget([],'MaxIter',7);` 从 `abnormal` 移入 `boundary`（**文本一字未改**）⇒ **6P+1W → 7P+0W** | §2 |
| C `allmargin` | **未动文件**；在 `docs/gaps.md` K46 附注② 追加用户裁决、在本文件与 `artifact-freeze.md` §6.4 登记「V2.0 挂起」 | §3 |

---

## 1. A 项：`kaiserord`（`signal.json`）

### 1.1 现状核实：迁移已生效，本次不改文件

- `signal.json` 当前 SHA-256 = `69270BE46267B9296557844872CDFAED7E9F2E989F9D7D54DAEEFFEEB2954C31`（11 104 B，mtime `2026-12-06 21:09:53 UTC`），**与 §6.2 冻结表第 27 行完全一致** ⇒ 本任务**没有改过它**。
- `git diff` 显示相对 HEAD（`12242fc`）的 `kaiserord` 段已是新写法：`setup` 由 `f=[0 0.4 0.5 1]` → **`f=[0.4 0.5]`**，`normal-3` 由 `[0 0.2 0.3 0.6 0.7 1]` → **`[0.2 0.3 0.6 0.7]`**，`boundary-4` 由 `[0 0.4 0.6 1]` → **`[0.4 0.6]`**；`dev`/频带结构未动，并在 `note` 里写清了迁移理由。
- ⇒ **「改输入」这件工作在批准前就已经由 toolbox 落进工作区**，本次批准的实质是**追认这次改动 + 补齐留痕/参照/计数**。**我没有为了让任务"看起来有改动"而再动一次文件**（再改一次只会制造第二个 SHA 和新的漂移）。

### 1.2 参照重采（MATLAB R2026a 现场真值）

`toolbox_compare.mjs` **每轮现场跑 MATLAB 取参照**（`runMatlabBatch`，见 `artifact-freeze.md` §6.2 末），json 里**不保存**任何参照值。
所以「重采参照」在本项目里的可执行形态 = **用 R2026a 现场重算并把值定档到报告**，本次即按此执行：

`probe_kaiserord_cur.m`（`.tmp/k2probe/refetch/`），`spawnSync` + Buffer + `TextDecoder('utf-8',{fatal:true})`，**16.1 s，stderr 0，`U+FFFD=0`**：

| 用例（当前文本） | MATLAB R2026a 结果 |
|---|---|
| `kaiserord(f,a,dev,2)`，`f=[0.4 0.5] a=[1 0] dev=[0.01 0.001]` | `n=73`，`Wn=0.45000000000000001`，`beta=5.6532600000000004`，`ftype=low` |
| `kaiserord(f,a,dev,4)` | `n=146`，`Wn=0.22500000000000001`，`beta=5.6532600000000004`，`ftype=low` |
| `kaiserord([0.2 0.3 0.6 0.7],[1 0 1],[0.01 0.001 0.01],2)` | `n=74`，`Wn=[0.25;0.64999999999999991]`，`beta=5.6532600000000004`，`ftype=stop` |
| `kaiserord([0.4 0.6],a,[0.1 0.1],2)` | `n=9`，`Wn=0.5`，`beta=0`，`ftype=low` |
| `kaiserord(f,a,[1e-6 1e-6],2)` | `n=157`，`Wn=0.45000000000000001`，`beta=12.26526`，`ftype=low` |
| `kaiserord([0 0.5 1],a,dev,2)` | **报错** `signal:kaiserord:InvalidRange`：频带边缘频率必须介于 0 和采样频率 Fs 的一半之间。 |
| `kaiserord(f,a,[-0.1 0.1],2)` | **报错** `shared_signalwavelet:util:integer:ArgumentMustBeIntegerValued`：参数必须为整数值。 |
| `kaiserord([0 0.4 0.5 0.9],a,dev,2)` | **报错** `signal:kaiserord:InvalidDimensionsLengthF`：F 的长度必须为 2*length(A)-2。 |
| （对照）旧写法 `kaiserord([0 0.4 0.5 1],a,dev,2)` | **报错** `signal:kaiserord:InvalidRange`（含 0 端点非法） |

### 1.3 自检口径（Leader 2026-12-07 11:04 定稿，凡引用必须用这句）

> **5 条合法用例（normal-1/2/3 + boundary-4/5）不再报错；abnormal-6/7/8 报错属设计（正确）；`--only-fn kaiserord` 8/8 PASS。**

- **成立的 5 条**：`normal-1/2/3`、`boundary-4/5` —— 迁移后输入合法，**不再报错**，且 TL 侧 8/8 全 PASS ⇒ **迁移方向正确**（不是"停手"情形）。
- **仍报错的 3 条**：`abnormal-6/7/8` —— **报错是用例设计**（异常用例本就该报错）。若要求它们也不报错，等于把 abnormal 用例改成 normal 用例。
- **禁止表述**：「7 条在 MATLAB 侧全不报错」——那会把 abnormal 的设计行为读成缺陷。该说法在 v1 版本节里出现过，已按 Leader 11:04 口径替换。

### 1.4 清单外的一条：`abnormal-8`（已裁定保留）

工作区 `kaiserord` 现有 **8 条**（normal 3 / boundary 2 / abnormal 3），而本批准清单（`2026-12-07-case-set-drift.md` §3.2 + 任务正文）列的是 **7 条**。
多出来的第 8 条是 `abnormal` 里的 `[n,Wn,beta,ftype]=kaiserord([0 0.4 0.5 0.9],a,dev,2);`，`git diff` 里是 `+` 行，**由 toolbox 在本批准之前加入**。

- **裁定（Leader 2026-12-07 11:04）**：**保留，不删**。理由不是"反正没坏"，而是**删除会丢覆盖，保留 + 登记才是可核的**。
- 我的处理：**未动、未删、未改其输入**；已在 `artifact-freeze.md` §6.4 给它**单独一条来源标注**（toolbox 早前加入、不在用户批准的 7 条内、经 platform 实跑验证为有效 abnormal），**不混进那 7 条里装作被批过**。
- 实跑结果：该条在 MATLAB 侧报 `InvalidDimensionsLengthF`、TL 侧同为报错 ⇒ 作为 abnormal 用例**行为正确**。
- 后续：Leader 将作为附录项报用户（"既有未登记用例，建议保留"），用户若要求删再删。

### 1.5 计数（before / after）

| 时点 | 命令 | 结果 |
|---|---|---|
| 变更前（本任务未改该文件）11:54:34 | `node tests/toolbox_compare.mjs --only-fn kaiserord` | **8 passed, 0 failed, 0 timeout, 0 crash, 0 warn**（42.3 s） |
| 变更后 11:01:39 | 同上 | **8 passed, 0 failed, 0 timeout, 0 crash, 0 warn**（10.8 s） |

trace：`run-trace-20261207-105454.jsonl`、`run-trace-20261207-110139.jsonl`；results 存档：`.tmp/utf8fix/after-kaiserord.results.json`。

---

## 2. B 项：`optimget-abnormal-7` 归位（`optimization.json`）

### 2.1 改动（只有分类归属，用例文本一字未改）

```diff
       "boundary": [
         "v=optimget(opts,'TolX',0);",
-        "v=optimget(opts,'TolX',[]);"
+        "v=optimget(opts,'TolX',[]);",
+        "v=optimget([],'MaxIter',7);"
       ],
       "abnormal": [
-        "v=optimget(opts,'Missing');",
-        "v=optimget([],'MaxIter',7);"
+        "v=optimget(opts,'Missing');"
       ]
```

依据：MATLAB R2026a `optimget([],'MaxIter',7)` **正常返回 7**（合法输入，见 `2026-12-07-458fn-which-all.md` 的 `optimget` 实跑表），挂在 `abnormal` 里 runner 只能记 WARN。

### 2.2 id 位移（`seq` 跨 kind 累加，必须记账）

| 旧 id | 文本 | 新 id |
|---|---|---|
| `optimget-abnormal-7` | `v=optimget([],'MaxIter',7);` | **`optimget-boundary-6`** |
| `optimget-abnormal-6` | `v=optimget(opts,'Missing');` | **`optimget-abnormal-7`** |
| `optimget-normal-1/2/3`、`boundary-4/5` | 不变 | 不变 |

⇒ 之后凡引用「`optimget-abnormal-7`」，**必须看清是哪一版**：旧版指 `[]` 那条，新版指 `'Missing'` 那条。

### 2.3 计数（before / after）

| 时点 | 命令 | 结果 |
|---|---|---|
| 变更前 10:58:43 | `node tests/toolbox_compare.mjs --only-fn optimget` | **6 passed, 0 failed, 0 timeout, 0 crash, 1 warn**（11.8 s） |
| 变更后 10:59:35 | 同上 | **7 passed, 0 failed, 0 timeout, 0 crash, 0 warn**（6.0 s） |

**预期 7 PASS 达成，无异常**。trace：`run-trace-20261207-105840.jsonl`、`run-trace-20261207-105935.jsonl`；
results 存档：`.tmp/utf8fix/before-cases-edit.results.json`、`after-optimget.results.json`。

文件：`optimization.json` 7 614 B（**字节数恰好未变**，只是字符串位置移动），mtime `2026-12-07 02:59:17 UTC`。

---

## 3. C 项：`allmargin` 5 条挂 V2.0（未动文件）

- `control.json` **SHA 未变**：`6D0476CE2210E1ABB955C5BF54910B5FD2ACE17EA4506321C00A712A48F167B7`（19 886 B，mtime `2026-12-06 20:31:30 UTC`）。
- 5 条 `allmargin` 用例**保留原样**：仍 `matlab:false`、仍 4 输出写法 `[Gm,Pm,Wcg,Wcp]=allmargin(...)`、**不删除、不移出**。
- 登记落点：
  - `docs/gaps.md` **K46 附注②** 追加「用户 2026-12-07 10:26 已裁决：保留条目与 `matlab:false`，不移出、不删除，登记为 V2.0 挂起」；
  - `artifact-freeze.md` **§6.4** 表格第 3 行；
  - 本文件 §3。
- 归属表述：**control/ctrlanalysis，V2.0 处理**（判因 6a 属"用例按旧契约写"，实现侧 struct 返回缺口归 V2.0，两者正交，见 `matlab-output-encoding.md` §10.2.C）。

---

## 4. 留痕总表（旧 SHA → 新 SHA / mtime / 原因 / 批准人）

| 文件 | 旧 SHA-256 | 新 SHA-256 | 字节 | mtime (UTC) | 变更原因 | 批准人 |
|---|---|---|---|---|---|---|
| `tests/toolbox_cases/optimization.json` | `EF90E3ED56761999537F71B5CFA99755EB206E255D801C728964349B6D0464CB` | `E5F98B1695EEC711940DE88D4F8C51CEBD4618701A4AAD83223FAC28B0E03FB2` | 7614 → 7614 | 2026-12-07 02:59:17 | `optimget` 的 `[]` 用例 `abnormal` → `boundary`，文本未改 | 用户 2026-12-07 10:26 |
| `tests/toolbox_cases/signal.json` | `69270BE46267B9296557844872CDFAED7E9F2E989F9D7D54DAEEFFEEB2954C31` | **同左（未改）** | 11104 | 2026-12-06 21:09:53 | 本任务未改；其内容已含 `kaiserord` 迁移（追认） | 用户 2026-12-07 10:26 |
| `tests/toolbox_cases/control.json` | `6D0476CE2210E1ABB955C5BF54910B5FD2ACE17EA4506321C00A712A48F167B7` | **同左（未改）** | 19886 | 2026-12-06 20:31:30 | 只登记不改文件 | 用户 2026-12-07 10:26 |

---

## 5. 复现命令

```powershell
# B 项计数（before / after 同一命令）
node tests\toolbox_compare.mjs --only-fn optimget

# A 项计数（本任务未改 signal.json，两次应一致）
node tests\toolbox_compare.mjs --only-fn kaiserord

# A 项 MATLAB 参照重采（独立探针，不占 runner）
node .tmp\k2probe\refetch\run_refetch.mjs probe_kaiserord_cur `
  "F:\软件开发\TensorLab\.tmp\k2probe\refetch" `
  "F:\软件开发\TensorLab\.tmp\k2probe\refetch\probe_kaiserord_cur"
```

> 跑 runner 前必须先确认为单实例（`artifact-freeze.md` §6.3）：本节三次 runner 调用均为串行、跑前 `node.exe` 只见到一个非 runner 的 `run_both.mjs` 进程、跑时为空表。

---

## 6. 未决 / 风险

1. **`kaiserord abnormal-8`**：已按 Leader 11:04 裁定**保留并单独登记**（`artifact-freeze.md` §6.4 独立来源标注）；等 Leader 作为附录项上报用户后，用户若要求删再删。**未改其输入、未删**。
2. **自检口径已定稿**（§1.3）：**5 条合法用例不再报错 + abnormal 报错属设计 + 8/8 PASS**；禁止使用「7 条全不报错」。
3. **`kaiserord` 8/8 PASS 是"当前实现已达"的状态**，不是本次改动带来的；它依赖 `toolbox/signal/kaiserord.m`（本轮 +102/−28）与本次用例集**同一工作区快照**。若该 `.m` 被回退，8/8 会掉回去——`TL-FULL-FROZEN-RERUN` 应把 `kaiserord.m` 与 `signal.json` 一起纳入快照校验。
4. **id 位移**：任何沿用旧 `optimget-abnormal-7`/`-6` 的文档/报告需按 §2.2 重新对文本，否则会指错条目。
5. **`signal.json` / `control.json` 的 mtime 早于冻结时点**，其 SHA 已在 §6.2 表内；本次未改，`TL-FULL-FROZEN-RERUN` 的前后哈希校验不受影响，**唯一变化的是 `optimization.json`（§6.2 新增 `24′` 行）**。

---

## 7. 勘误（2026-12-09 追加，**不改动上文任何一行**）

> 追加人：platform-eng-lead（本轮发现者）。Leader 2026-12-09 05:17 指派。
> 纪律：**只追加、不回写原句**——§1 等处原文保持当初写法，勘误以本节为准。

### 7.1 对 §1「A 项」表中一行括号注的更正

**原句**：「（对照）旧写法 `kaiserord([0 0.4 0.5 1],a,dev,2)` | **报错** `signal:kaiserord:InvalidRange`（含 0 端点非法）」

- **原表述**：「含 0 端点非法」——把该次报错归因到 `f` 的 **0 端点**。
- **反例（实测，MATLAB R2026a）**：`kaiserord([0 0.5], [1 0], [0.01 0.001], 2)` ⇒ **`STATUS=OK`**，`n=15`、`Wn=0.25`、`beta=5.65326`。**0 端点是合法的。**
- **新表述**：`f = [0 0.4 0.5 1]` 报错的真因是 **Nyquist 端点 `f == fs/2`**（实测：`[0.5 1]` ERR、`[0.2 1]` ERR、`[0 1]` ERR、`[0 0.5]` OK、`[0.2 0.5]` OK），**不是 0 端点**。该向量同时是 4 边（`2*numel(A)` 旧形态），长度口径也参与，两项当时未分离变量。
- **为何当时会错**：原对照只测了一个**同时含 0 与 Nyquist、且是 4 边**的向量，三个变量混在一起，无法分离归因。

### 7.2 该错误前提的下游依赖核查（Leader 要求）

对 `docs\review\` 下全部 **77 个** `2026-12-07-*.md` 检索 `0 端点` / `含 0` / `端点非法`，**仅 2 处命中**：

| 位置 | 是否依赖该错误前提 |
|---|---|
| 本文件 §1 的该括号注 | **是**，已由 §7.1 更正（原句保留不改） |
| `2026-12-07-case-set-drift.md:74`「`f` 由 `[0 0.4 0.5 1]`（含 0 与 1 端点，长度 = `2*numel(A)`）改为…」 | **否**——对输入形态的**中性描述**，非「非法」因果结论；其结论 `2*length(A)-2` 经本次实测**成立** |

另核 `docs\gaps.md` K45（4 处 identifier 差异）**不含端点合法性主张**，不受影响。

**结论：经查无其他结论 / 决定依赖该错误前提。**

### 7.3 本条对 `kaiserord.m` 与 demos 的影响（澄清，非本文件原结论）

- **`kaiserord.m` 无需修改**：`:38` `if fr(kp) < 0 || ~(fr(kp) < 1)` 与 MATLAB **逐点等价**（`fr==0` 放行、`fr>=1` 拒绝）；拟采用的 2 边输入 `kaiserord([0.2 0.3],[1 0],[0.01 0.001],2)` 两侧输出 `n=73` / `Wn=0.25` / `beta=5.6532600000000004` / `ftype=low`，**四项逐位相同**（`%.17g` 全精度）。
- **`demos\signal_toolbox.m:50` 才是错的一方**：它仍用 4 边旧写法，在 MATLAB 与 TL **两侧都报错**，导致 `demo_reports_have_expected_shape` 与 `all_demos_run_without_errors` 自 2026-12-07 起持续红（`run` 退出码 1）。修法见 `docs\review\2026-12-09-kalman-disambig\FULL-TEST-VERDICT.md` §7 / §10。

### 7.4 证据出处（可复核）

- `docs\review\2026-12-09-kalman-disambig\raw\PEL_MATLAB_KAISERORD_DEMO_INPUT.out.txt` — 1,297 B / `34B944EBC82D1F80489A2CC65A7BD6981B0AD6B132019FF5981BF929E617A216`
- `docs\review\2026-12-09-kalman-disambig\raw\PEL_MATLAB_KAISERORD_ENDPOINTS.out.txt` — 1,217 B / `C19ADDEDEA368B20966DFE6F6CEF543B5CE9B2CDFEF3FD84927D1EF87E9479E5`
- `docs\review\2026-12-09-kalman-disambig\FULL-TEST-VERDICT.md` §7（MATLAB 裁定）/ §10（双向对拍）/ §11（本节扩大复核）

