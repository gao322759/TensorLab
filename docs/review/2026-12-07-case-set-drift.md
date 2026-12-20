# 用例集漂移核查：当前 32 个 case json vs `ml_all.m`（01:23:12 行为快照）

> 2026-12-07 06:50 ｜ 工程支撑（platform-eng-lead） ｜ 结论一句话：
> **当前用例集与 K2 六桶/74 条所依据的 01:23 版不是同一版——22 条用例的输入被改过（其中 18 条就在 74 条内），另有 8 个用例 id 因重编号已不存在。**
> **但 `toolbox_compare.mjs` 每次现场跑 MATLAB 取参照，其跑分不受此漂移影响**；受影响的只有「拿 `ml_out.log`(01:23) 当参照」的那批分析。

---

## 1. 数据源与方法

| 项 | 内容 |
|---|---|
| 旧版侧 | `C:\Users\Public\k2ml\ml_all.m`，322 478 B，mtime **01:23:12**，438 个 CASE 块——即生成 `ml_out.log`（111 887 B，mtime 02:01:02）的同一份脚本 |
| 新版侧 | `tests/toolbox_cases/*.json`，**32 个文件、372 128 B**，全量被 runner 加载（`tests/toolbox_compare.mjs:158` `readdirSync(casesDir).filter(f => f.endsWith(".json"))`，无白名单、无排除项） |
| 比对口径 | **只看输入/参数**：`setup` + `code` 的计算语句，去空白/去注释后逐字比。`matlab` / `compare` / `tol` / `note` 属元数据，其变化不改变旧参照的有效性 |
| 用例 id | 与 runner `:196-225` 完全同构：`seq` 跨 kind 累加，`id = <函数名>-<kind>-<seq>` |
| 复现 | `node .tmp\utf8fix\cases_diff.mjs 'C:\Users\Public\k2ml\ml_all.m' tests\toolbox_cases .tmp\utf8fix\cases-drift.md` |

### 1.1 `ml_all.m` 是「行为快照」，不是「用例集快照」
它只有送进 MATLAB 的 CASE 语句（`setup`+`code`），**没有 `expect`/`compare`/`tol`/`matlab` 字段**。
⇒ 它能证明「当时算了什么」，**不能**证明「当时期望什么」；不得当「01:23 版 json」使用。

### 1.2 git 不可复原
`git log -- tests/toolbox_cases/` 全仓**只有一次提交**动过该目录：`a307cad`（2026-11-12 19:57，TensorLab 0.3.0 release）。
**01:23 之后的全部改动都在工作区、未提交 ⇒ git 里没有 01:23 版 json。** 本报告的旧版侧只能靠 `ml_all.m` 复原。

---

## 2. 总账

| 指标 | 条数 |
|---|---:|
| 当前用例总数（32 个 json） | 3 223 |
| 与 `ml_all.m` 输入**完全一致** | 408 |
| **输入已变（旧 MATLAB 参照对这 22 条失效）** | **22** |
| 01:23 批内有、当前 json **已无此 id** | 8 |
| 不在 01:23 批内（该批只覆盖 438 例，其余 2 793 例本就无旧参照可比，**不构成漂移**） | 2 793 |

> 408 + 22 + 8 = 438，与 `ml_all.m` 的 CASE 总数闭合。

按文件分布（32 个文件全量，按 `same+changed+notIn` 与 `ml_all.m` 交集列）：

| 文件 | mtime | 用例数 | 输入一致 | 输入已变 | 不在 01:23 批内 |
|---|---|---:|---:|---:|---:|
| `control.json` | 2026-12-07 04:31:30 | 220 | 105 | **6** | 109 |
| `signal.json` | 2026-12-07 05:09:53 | 137 | 75 | **9** | 53 |
| `stats.json` | 2026-12-07 04:05:27 | 119 | 94 | **4** | 21 |
| `optimization.json` | 2026-12-07 04:05:11 | 74 | 64 | **3** | 7 |
| `datafun.json` | 2026-12-03 20:58 | 166 | 7 | 0 | 159 |
| `image.json` | 2026-10-18 23:07 | 196 | 35 | 0 | 161 |
| `ops.json` | 2026-12-03 20:58 | 91 | 28 | 0 | 63 |
| `timefun.json` 等其余 25 个 | ≤ 2026-12-03 | 2 220 | 0 | 0 | 2 220 |
| **合计** | — | **3 223** | **408** | **22** | **2 793** |

> 只有 4 个文件存在「输入已变」（22 条）；另 3 个文件（`datafun`/`image`/`ops`）有部分用例落在 01:23 批内且输入一致；其余 25 个文件与 01:23 批无交集（该批仅覆盖 438 例）。

---

## 3. 22 条「输入已变」明细

### 3.1 `control.json`：`d2c` / `d2d` 各 3 条——**API 形参变化**
旧版显式传采样时间（`d2c(sysd,0.1)`、`d2d(sysd,0.1,0.2)`），新版改为默认（`d2c(sysd)`、`d2d(sysd,0.2)`），`'tustin'` 的位置也随之变。

| 用例 | 当前输入 | 01:23 输入 |
|---|---|---|
| `d2c-normal-1` | `sys=tf([1],[1 2 1]); sysd=c2d(sys,0.1); sysc=d2c(sysd); h1=evalfr(sysc,1); h2=evalfr(sysc,0.5)` | `… sysc=d2c(sysd,0.1); …` |
| `d2c-normal-2` | `… sysc=d2c(c2d(tf([1 1],[1 2 3]),0.2)); …` | `… sysc=d2c(sysd,0.1,'tustin'); …` |
| `d2c-normal-3` | `… sysc=d2c(tf([1 0.5],[1 -1.5 0.56],0.1)); …` | `… sysc=d2c(c2d(tf([1 1],[1 2 3]),0.2),0.2); …` |
| `d2d-normal-1` | `… sd=d2d(sysd,0.2); …` | `… sd=d2d(sysd,0.1,0.2); …` |
| `d2d-normal-2` | `… sd=d2d(c2d(tf([1 1],[1 2 3]),0.2),0.1); …` | `… sd=d2d(sysd,0.1,0.2,'tustin'); …` |
| `d2d-normal-3` | `… sd=d2d(c2d(tf([2],[1 3 2]),0.05),0.15); …` | `… sd=d2d(c2d(tf([1 1],[1 2 3]),0.2),0.2,0.1); …` |

### 3.2 `signal.json`：`kaiserord` 7 条——**`f` 从含 Nyquist 端点改为过渡带边界**
`f` 由 `[0 0.4 0.5 1]`（含 0 与 1 端点，长度 = `2*numel(A)`）改为 `[0.4 0.5]`（过渡带边界，长度要求变为 `2*length(A)-2`）。
**这正是 leader 关注的「kaiserord 迁移」**：迁移确实改了输入，不只是 `matlab` 字段。

| 用例 | 当前输入（节选） | 01:23 输入（节选） |
|---|---|---|
| `kaiserord-normal-1` | `f=[0.4 0.5]; … kaiserord(f,a,dev,2)` | `f=[0 0.4 0.5 1]; …` |
| `kaiserord-normal-2` | `f=[0.4 0.5]; … kaiserord(f,a,dev,4)` | `f=[0 0.4 0.5 1]; …` |
| `kaiserord-normal-3` | `… kaiserord([0.2 0.3 0.6 0.7],[1 0 1],[0.01 0.001 0.01],2)` | `… kaiserord([0 0.2 0.3 0.6 0.7 1],[1 0 1],…)` |
| `kaiserord-boundary-4` | `… kaiserord([0.4 0.6],a,[0.1 0.1],2)` | `… kaiserord([0 0.4 0.6 1],a,[0.1 0.1],2)` |
| `kaiserord-boundary-5` | `f=[0.4 0.5]; … kaiserord(f,a,[1e-6 1e-6],2)` | `f=[0 0.4 0.5 1]; …` |
| `kaiserord-abnormal-6` | `f=[0.4 0.5]; … kaiserord([0 0.5 1],a,dev,2)` | `f=[0 0.4 0.5 1]; …` |
| `kaiserord-abnormal-7` | `f=[0.4 0.5]; … kaiserord(f,a,[-0.1 0.1],2)` | `f=[0 0.4 0.5 1]; …` |

### 3.3 `optimization.json`：`optimget` 3 条——`'Missing'` 换成真实选项名
| 用例 | 当前输入 | 01:23 输入 |
|---|---|---|
| `optimget-normal-3` | `opts=struct('MaxIter',100,'TolX',1e-6); v=optimget(opts,'MaxIter',42)` | `… v=optimget(opts,'Missing',42)` |
| `optimget-boundary-4` | `… v=optimget(opts,'TolX',0)` | `… v=optimget(struct(),'Missing',0)` |
| `optimget-boundary-5` | `… v=optimget(opts,'TolX',[])` | `… v=optimget(struct(),'Missing',[])` |

> ⚠ **这条直接改变 `optimget` 4 条（含 `optimget-abnormal-6`）的判因材料**：01:23 版传的是**不存在的选项名 `'Missing'`**（合法的 abnormal 手法，MATLAB 报「选项名称 'Missing' 无法识别。」才对），当前版改成真实选项名。因此**「TL 静默回退是缺陷」这一判因，只能对准当前版的输入**，不能引用 `ml_out.log` 的旧输入论证。

### 3.4 `signal.json`：`freqs` 2 条
| 用例 | 当前输入 | 01:23 输入 |
|---|---|---|
| `freqs-normal-2` | `b=[1 2]; a=[1 2 1]; w=logspace(-1,1,8); h=freqs(b,a,5)` | `… h=freqs(b,a,0)` |
| `freqs-boundary-4` | `… h=freqs(b,a,1)` | `… h=freqs(b,a,0)` |

### 3.5 `stats.json`：`mle` 4 条——位置参数改成名值对
| 用例 | 当前输入 | 01:23 输入 |
|---|---|---|
| `mle-normal-2` | `x=[1 2 3 4 5]; phat=mle(x,'Distribution','normal')` | `… phat=mle(x,'normal')` |
| `mle-normal-3` | `… phat=mle([1 2 4 8],'Distribution','exponential')` | `… phat=mle([1 2 4 8],'exponential')` |
| `mle-boundary-4` | `… phat=mle([1 2],'Distribution','normal')` | `… phat=mle([1 2],'normal')` |
| `mle-boundary-5` | `… phat=mle([0 1 2 3 4],'Distribution','poisson')` | `… phat=mle([0 1 2 3 4],'poisson')` |

---

## 4. 8 个 id 已不存在：**用例重编号**

`d2c-boundary-4/5`、`d2c-abnormal-6/7`、`d2d-boundary-4/5`、`d2d-abnormal-6/7`。

原因：`d2c`/`d2d` 的 `normal` 从 3 条增到 6 条，而 `seq` **跨 kind 累加**，于是 `boundary`/`abnormal` 的序号整体后移（当前 `d2c` 的 `boundary` 是 `-7…-10`、`abnormal` 是 `-11/-12`）。

**结论：跨版本按 id 对齐是不安全的，必须按代码文本对齐。** `triage.tsv` 里 `d2c-boundary-4/5`、`d2d-boundary-4/5` 这 4 条 id 在当前用例集里**已无法解析**（悬空 id）；同一条代码现在挂在别的 id 上。

---

## 5. 对既有结论的影响（必须按此口径引用）

### 5.1 不受影响：`toolbox_compare.mjs` 的跑分
runner **每次现场跑 MATLAB 取参照**（`runMatlabBatch` → `spawnSync(MATLAB.exe, ['-batch', …])`），参照与当次用例集同版本生成。
⇒ **其 PASS/FAIL/WARN 不因用例集版本漂移而失效。**

### 5.2 受影响：K2 六桶（360）/ 74 条
这两批的 MATLAB 参照是 `ml_out.log`（01:23，`ml_all.m` 生成），**与当前用例集不同版**：

- 22 条输入已变的用例中，**18 条在 74 条内**：
  `d2c-normal-1/2/3`、`d2d-normal-1/2/3`、`optimget-normal-3`、`optimget-boundary-4/5`、`kaiserord-normal-1/2/3`、`kaiserord-boundary-4/5`、`mle-normal-2/3`、`mle-boundary-4/5`。
- 另 4 个在 74 条内的 id 已不存在：`d2c-boundary-4/5`、`d2d-boundary-4/5`。
- 我此前的 74 条重取（`.tmp\k2probe\refetch\refetch_k44.m`）是**从 `ml_all.m` 抽块**生成的 ⇒ 它取到的 identifier/message 也是 **01:23 版输入**的报错，不是当前版。
- 未在 74 条内的 4 条：`freqs-normal-2`、`freqs-boundary-4`、`kaiserord-abnormal-6/7`。

**因此（三条处置建议，待 leader 定）**：
1. 74 条表若要作为**当前版**证据，须用当前 `*.json` 重建 `refetch_k44.m` 再取一次（同一脚本换数据源即可，17 s）；
2. 若继续沿用 01:23 版证据，正文必须写明「依据 01:23 版用例输入」，并列出上述 18+4 条；
3. `triage.tsv` 中被重编号的 4 个 id 须改成**代码文本定位**，否则回填会错位。

> **后续（2026-12-07 09:00 已执行）**：leader 已裁定重取，结果见 `docs/review/2026-12-07-k44-refetch-current.md`——
> **51 条仍报错（identifier+message 与 01:23 版逐字一致）、23 条不再报错**；`6a=30` 不变，`K44 输入侧 44` 按当前版为 **21**（22 条由输入变化解释 + 1 条 `kalman-normal-3` 未定性）。
> 4 个悬空 id 已按语义映射到 `d2c/d2d-boundary-7/8`（映射表见该文 §6），`cur_map.tsv` 已落盘。

### 5.3 与本轮 `:496` 编码修复无关
编码修复只改 MATLAB 输出文本的解码方式，不改用例集、不改数值路径；其 A/B 验证见 `docs/testing/artifact-freeze.md` §6.1。

---

## 6. 未能确证的部分（不猜）
- `control.json`(04:31) / `optimization.json`(04:05) / `stats.json`(04:05) / `signal.json`(05:09) **各自是谁、在哪个任务里改的**：git 无提交，工作区无 diff 基线 ⇒ **不可追溯**，只能记录 mtime 与内容差分。若需追责/追因，只能问对应 owner 或查会话记录。
- 01:23 与当前之间是否存在**中间版本**（改了又改回）：无法判定，仅能比较两端。
