# 74 条 `ML_ERR_ONLY` 按当前用例集重取：51 仍报错 / 23 已失效

> 2026-12-07 09:55 ｜ 工程支撑（platform-eng-lead）
> 一句话：**用当前 `tests/toolbox_cases/*.json` 的输入重跑，74 条里 51 条 MATLAB 仍报错（identifier+message 与 01:23 版逐字一致），23 条不再报错。**
> ⇒ `74 = 6a 30 + K44 输入侧 44` 里的 **44 是旧版用例的产物，按当前版应为 21**；**`6a = 30` 不受影响**（30 条全在「仍报错」的 51 条内）。
> ⚠ **「21」的定性已修正（Leader 2026-12-07 12:04 定稿，见 §5.1）**：本文所有出现的「21 条仍报错」一律读作
> **「21 条非 arity 输入校验缺口（16 校验缺口 + 4 particleswarm 两侧同报错 + 1 id 已不存在）」**，
> **不得**再作 K44 的验收分母；K44 验收口径 = **双探针 + 7 test canary**。

---

## 1. 方法与证据（全部 raw Buffer 直采）

| 项 | 内容 |
|---|---|
| 旧版 | `refetch_k44.m`（数据源 `ml_all.m`，01:23）→ `k44.stdout.bin` 11 073 B / 74 条 IDERR |
| 复跑校验 | 同一旧脚本再跑一次 → `k44c.*`，**11 073 B 完全相同、`iderr_rows=74`** ⇒ 旧结果**可复现**，不是偶发 |
| 新版 | `refetch_cur.m`（数据源**当前 32 个 json**）→ `cur.stdout.bin` **7 730 B**、`cases_seen=74`、**`iderr_rows=51`**、`cases_without_error=23` |
| 采集方式 | `spawnSync(MATLAB.exe,['-batch',…],{encoding:'buffer'})`，`TextDecoder('utf-8',{fatal:true})`，`stdout/stderr` 均落原始 `.bin`；本次 `utf8_fatal_error=null`、`roundtrip=true`、`U+FFFD=0` |
| 脚本 | `build_refetch_current.mjs` / `diff_k44.mjs`，均在 `.tmp\k2probe\refetch\` |

## 2. 逐条对照结果

| 判定 | 条数 |
|---|---:|
| identifier + message **逐字一致** | **51** |
| 仅 message 变 | 0 |
| **identifier 变** | 0 |
| **MATLAB 不再报错** | **23** |
| 合计 | 74 |

明细表（74 行，含旧/新 identifier 与 id 映射方式）：`.tmp\k2probe\refetch\k44_v2_diff.md`

## 3. 23 条「不再报错」逐函数分解（与 §4.5 的 44 条构成精确吻合）

| 函数 | 不再报错 | 当前 id | 原因（输入已变，见 `2026-12-07-case-set-drift.md`） |
|---|---:|---|---|
| `d2c` | 5 | normal-1/2/3、boundary-7/8 | 显式 Ts 实参被默认化（`d2c(x,0.001)` → `d2c(x)`）；R2026a 不再接受数值 Ts，旧写法必然 `Control:transformation:d2c12` |
| `d2d` | 5 | normal-1/2/3、boundary-7/8 | 同上（旧 `d2d(x,0.1,1)` → 新 `d2d(x,1)`） |
| `kaiserord` | 5 | normal-1/2/3、boundary-4/5 | `f` 从含 Nyquist 端点（`[0 0.4 0.5 1]`，长度 `2*numel(A)`）改为过渡带边界（`[0.4 0.5]`）⇒ 输入合法，不再 `InvalidRange` |
| `mle` | 4 | normal-2/3、boundary-4/5 | 位置参数改 `'Distribution'` 名值对 ⇒ 合法调用 |
| `optimget` | 3 | normal-3、boundary-4/5 | `'Missing'` → 真实选项名 ⇒ 合法调用 |
| `kalman` | 1 | normal-3 | **输入未变，属未定性，见 §4** |
| **合计** | **23** | | |

## 4. `kalman-normal-3`：输入没变却不再报错 ⇒ **未定性，不进任何计数**

三条证据：

1. 该用例输入在 01:23 与当前**逐字相同**（`showfn.mjs` 归一化比对：`SAME`）：`sys=ss(...); Q=eye(2); R=1; [L,P]=kalman(ss(-1,1,1,0),1,1);`
2. **旧脚本报错、且可复现**：`refetch_k44.m` 两次运行都在该块产出 `Control:ltiobject:subsref5`（`使用两个或多个下标选择或删除所有元素，如 "sys(:,:)" 命令所示。`）
3. **隔离与顺序复跑均不报错**：单例跑两次 `IDOK L=2x1`；按 `kalman-normal-1 → 2 → 3` 顺序跑，`k3` 仍 `IDOK L=2x1`（`probe_kalman.m` / `probe_kalman_order.m`）

⇒ 现象**不可归因于输入**；也**未能在最小脚本中复现**。只能记为「未定性：疑与旧脚本会话内其他用例的前置状态有关（最小复现失败）」。**该条不参与 6a/K44 的任何计数**，需单列复核。

## 5. 与 `6a = 30` / `K44 输入侧 = 44` 的关系（**这是必须改口径的地方**）

> **性质别写错（leader 2026-12-07 10:09 裁定）**：下面「输入已失效」的 22 条**不是坏用例**——
> 它们在 MATLAB 侧**正常返回有效值**，只是当年 K2 分析把「01:23 版参照下 MATLAB 报错」的用例计进了 `ML_ERR_ONLY 74`。
> 准确表述：**这些条目的参照已过期，应单列为「参照过期·待重采」，既不计入 K44 输入侧，也不计入 PASS 分母的"通过"。**

| 口径 | 旧值（01:23 输入） | 当前版 | 说明 |
|---|---:|---:|---|
| `ML_ERR_ONLY` 总数 | 74 | **51** | 23 条输入变了、MATLAB 不再报错 |
| ⑥a 用例侧契约不符 | 30 | **30（不变）** | 30 = testobj 13 + sortrowsc 5 + stft 7 + allmargin 5，**全部落在仍报错的 51 条内**，且 identifier/message 逐字一致 |
| ③ K44 输入侧 | 44 | **21（+1 未定性）**※ | 51 − 30 = 21；原 44 中 22 条由输入变化解释、1 条（kalman-normal-3）未定性。**※21 不是缺陷计数，构成见 §5.1** |
| 校验 | 74 = 30 + 44 ✔ | 51 = 30 + 21 ✔；另有 23 = 22（输入已变）+ 1（kalman 未定性）在「不报错」侧 | `kalman-normal-3` 属不报错侧，**不在 51 内** |

> ⚠ **措辞纠正（我自己的口径澄清）**：`kalman-normal-3` 属于「当前不报错」的 23 条之一，因此它**不在** 51 里；51 = 30（6a）+ 21（仍报错的输入侧）。23 = 22（输入已变）+ 1（kalman 未定性）。

**结论**：
- **`6a = 30` 保持不变**，但其依据从「01:23 版原文」升级为「当前版原文，且逐字相同」——这是更强的证据。
- **`K44 输入侧 44` 不能再作为「实现侧缺陷条数」使用**：其中 22 条是**用例输入过时**造成的（旧调用式被 R2026a 移除 / 用例改参数），不是 TL 缺陷；1 条未定性。按当前版只剩 **21 条仍报错**（**其构成见 §5.1：16 校验缺口 + 4 particleswarm 两侧同报错 + 1 id 已不存在；该 21 条不得作 K44 分母**）。
- 因此 `74 = 30 + 44` 应改写为 **`74（01:23 版）= 30（6a，仍成立）+ 22（输入已失效）+ 1（未定性）+ 21（当前仍报错）`**，并注明这是**跨版本混合口径**，不可再当单一分母。

### 5.1 「21」的定性修正 —— 它不是 K44 的分母（Leader 2026-12-07 12:04 定稿，numeric 逐条重判）

> **方法**：id 按 `toolbox_compare.mjs` 的 **seq 跨 kind 累加**重新生成（分类移动会让 id 位移，引用一律按用例文本核，不按旧 id 核），逐条重判 21 条的成因。

| 类别 | 条数 | 说明 |
|---|---:|---|
| ① 值域 / 类型 / 尺寸的**输入校验缺口** | **16** | `mustBeNonnegative`、`InputSizeMismatch`、`expectedNonempty`、`InvalidPropName`、`kalman2`、`convnc:UnsupportedDataType`、`BadFlagReduction`、`WrongNumberArgs` 等 |
| ② **particleswarm** 两侧本来都报错 | **4** | 不构成 TL 单侧缺陷 |
| ③ 当前 json **已无此 id** | **1** | `optimget-abnormal-6` —— 本批 `optimization.json` 改动后该用例 id 位移为 `abnormal-7`（见 `2026-12-07-case-set-approved-edits.md`） |
| **合计** | **21** | 16 + 4 + 1 = 21 ✔ |

**定稿口径（三条）**：

1. 本文（及任何下游引用）中出现的 **「21 条」** 一律读作 **「21 条非 arity 输入校验缺口」**，**另立清单**管理，**不再作为 K44 的验收分母**。
2. **K44 验收 = 双探针 + 7 test canary**；"21 条报错"**不能**当选通过/不通过判据，也**不能**与 `6a = 30` 相加成"总缺口"。
3. §5 表格里「③ K44 输入侧 44 → 21」这一行**降级为历史对照**（说明"旧 44 里有多少还报错"），**不是**缺陷计数。


## 6. 4 个悬空 id 的处理（leader 问的第 ③ 项）

`d2c-boundary-4/5`、`d2d-boundary-4/5` 在 `triage.tsv` 里是**悬空 id**（当前 json 无此 id）。它们**不是被删**，而是**被改写**（显式 Ts 实参被默认化），故代码文本也不同，机器无法自动对齐。按语义映射入重取脚本：

| 旧 id（triage） | 旧代码 | 当前 id | 当前代码 |
|---|---|---|---|
| `d2c-boundary-4` | `d2c(c2d(sys,0.001),0.001)` | `d2c-boundary-7` | `d2c(c2d(sys,0.001))` |
| `d2c-boundary-5` | `d2c(c2d(sys,1),1)` | `d2c-boundary-8` | `d2c(c2d(sys,1))` |
| `d2d-boundary-4` | `d2d(sysd,0.1,0.1)` | `d2d-boundary-7` | `d2d(sysd,0.1)` |
| `d2d-boundary-5` | `d2d(sysd,0.1,1)` | `d2d-boundary-8` | `d2d(sysd,1)` |

**它们算不算在 74 里？** —— 算：这 4 条**确实在 01:23 版里报过错**，是当年 74 的合法成员；但**在当前版里它们已经不再是「报错的用例」**（同 §3 的 d2c/d2d 组）。
**处置建议**：`triage.tsv` 的 4 条悬空 id 一律改为「旧 id → 当前 id」双列登记，**不得再用单 id 索引**；任何回填/统计脚本改为按 `cur_map.tsv` 映射后再 join。

## 7. 影响面（不扩大化）

- **不影响 `toolbox_compare.mjs` 的跑分**：它每次现场跑 MATLAB 取参照，参照与当次用例集同版（见 `artifact-freeze.md` §6.2）。
- **影响**：所有引用 `ml_out.log`(01:23) 作参照的分桶——K2 六桶 360、74 条表、`triage.tsv` 派生的任何「实现侧缺陷条数」。
- **未变**：`360 = 240+12+46+0+32+30` 的桶内合计不受影响（桶③ 的构成需按 §5 重述，桶③ 总条数 46 是「TL 跑出值」侧的另一套切法，未在此次重取范围内）。

## 8. 复现

```powershell
# 生成当前版重取脚本
node .tmp\k2probe\refetch\build_refetch_current.mjs .tmp\k2probe\triage.tsv C:\Users\Public\k2ml\ml_all.m tests\toolbox_cases .tmp\k2probe\refetch\refetch_cur.m .tmp\k2probe\refetch\cur_map.tsv
# 跑（raw Buffer + fatal UTF-8）
node .tmp\k2probe\refetch\run_refetch.mjs refetch_cur 'F:\软件开发\TensorLab\.tmp\k2probe\refetch' 'F:\软件开发\TensorLab\.tmp\k2probe\refetch\cur'
# 对照
node .tmp\k2probe\refetch\diff_k44.mjs .tmp\k2probe\refetch\k44.idmsg.tsv .tmp\k2probe\refetch\cur.idmsg.tsv .tmp\k2probe\refetch\cur_map.tsv .tmp\k2probe\refetch\k44_v2_diff.md
```
