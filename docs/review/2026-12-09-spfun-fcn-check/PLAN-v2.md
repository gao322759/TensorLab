# spfun fcn 校验 —— 方案 v2（真值落地版）

- 任务：`TL-L7-SPFUN-FCN-CHECK-FIX`
- 状态：**只写方案，未改一行实现**（构建冻结中，compare 绑在 exe `bb986306…79de`）
- 本文件 **取代** `PLAN.md` §4 的三条方案骨架；`PLAN.md` 本体未动（其 sha 已对外发过，见 §8）
- 采集时刻：2026-12-09 20:29–20:31（MATLAB 单次 `-batch`，180 s 上限，未超时、未杀进程；TL 侧走 `.tmp\run3.cjs`，MS=882）
- 行数口径：一律 **口径 B（数 0x0A）**，与 bytes 并列
- 定位口径：本 repo 无 git、行号会漂 ⇒ 每个定位都写「文件 : 行 + 原文片段 + 读取时三元组」

---

## §0 一句话结论

`fcn` 校验必须插在 **`S` 类型校验之前**（MATLAB 双非法时报的是 `feval` 的错，不是 `mustBeFloat`）；
`char` 作 `fcn` **MATLAB 接受**，且 **TL 冻结 exe 已具备支撑能力**（`feval('sqrt',4)=2`、`str2func('sqrt')` 可用）
⇒ **本单不需要拆成两件、不需要扩层，全部改动留在 L7 的 `spfun.m` 内。**

---

## §1 新增真值（自采，原文 + 三元组）

### 1.1 MATLAB R2026a 侧（`ML_spfun_u1u3.stdout.txt`，803 B / `B969651A402DEFA9E44F9DC92BA59BDD182DF4808D11903747EF93E2A8D9B7BA` / LF 17；stderr 0 B / `E3B0C442…52B855`）

| 格 | 调用 | 形态 | 原文 |
|---|---|---|---|
| U1a | `spfun(1,'abc')` | fcn 非法 + S 非法 | `ERR id=MATLAB:feval:argMustBeStringOrHandle` / `msg=要计算的函数必须表示为字符串标量、字符向量或 function_handle 对象。` |
| U1b | `spfun(1,sparse([4 0;0 9]))` | fcn 非法 + S 合法 | 同上（同 id 同 msg） |
| U1c | `spfun(@sqrt,'abc')` | fcn 合法 + S 非法 | `ERR id=MATLAB:math:mustBeFloat` / `msg=数据类型无效。参量必须为双精度值或单精度值。` |
| U1d | `spfun(@sqrt,sparse([4 0;0 9]))` | 双合法（对照） | `NOERR class=double full=[2 0;0 3] nnz=2` |
| U2 | `spfun('sqrt',sparse([4 0;0 9]))` | **char 作 fcn** | `NOERR class=double full=[2 0;0 3] nnz=2` |
| U3 | `spfun('sqrt')` | 单参 | `ERR id=MATLAB:minrhs` / `msg=输入参数的数目不足。` |

**顺序判定（U1 四格联合）**：双非法(U1a) 报 `feval` 错、fcn 合法+S 非法(U1c) 报 `mustBeFloat`
⇒ **`fcn` 校验在前，`S` 类型校验在后**，无歧义。`spfun(1,'abc')` 里 `'abc'` 从未走到类型校验。

数值独立核算（不互证）：`sqrt(4)=2`、`sqrt(9)=3` ⇒ `full = [2 0;0 3]`、`nnz=2`；U2 与 U1d 同值，说明 char 分支与 handle 分支**结果完全相同**。

### 1.2 TL 侧（冻结 exe `tensorlab-filename-v2-BB986306-20261209-084436.exe`，`spfun_probe2.stdout.txt`，745 B / `183BFE9D6B5893C15BB8570D04E71C2A697B1C0206BD44164271A077291E1043` / LF 30；stderr 14 B / `CD8A5897DFA58DBBF67AA3E97B4192418A7E01B93DF059B8E3AB6CBAC2C9B49A` = `[VM 463.0 ms]`；exit 2 B / `9A271F2A…3AB86AA` = `0`）

能力探测（**这是决定"是否扩层"的那一节**）：

```
PROBE class(sqrt)      class=char
PROBE isa_char_sqrt    isa=0
PROBE ischar_sqrt      ischar=1
PROBE str2func         class=function_handle v=2
PROBE feval(char)      v=2
PROBE feval(handle)    v=2
```

⇒ **TL 支持字符串函数名**：`feval('sqrt',4)=2`、`str2func('sqrt')` 返回 `function_handle` 且可调用、`isa/ischar/class` 三者与 MATLAB 一致。

现状 6 格：

| 格 | 调用 | TL 现状 | 与 MATLAB 差异 |
|---|---|---|---|
| U1a | `spfun(1,'abc')` | `ERR MATLAB:math:mustBeFloat` / `Invalid data type. Argument must be double or single.` | **顺序相反**（S 校验在前） |
| U1b | `spfun(1,sparse([4 0;0 9]))` | `ERR RunMat:IndexOutOfBounds` / `Index out of bounds` | 应为 `feval` 错 |
| U1c | `spfun(@sqrt,'abc')` | `ERR MATLAB:math:mustBeFloat` / 英文 msg | **id 已对齐**，仅 message 语种不同（locale） |
| U1d | `spfun(@sqrt,sparse([4 0;0 9]))` | `NOERR full=[2 0;0 3] nnz=2` | **一致**（回归锚点） |
| U2 | `spfun('sqrt',sparse([4 0;0 9]))` | `ERR RunMat:IndexOutOfBounds` | MATLAB 有值 ⇒ 当前是**缺口**，但 L7 可补 |
| U3 | `spfun('sqrt')` | `ERR RunMat:NotEnoughInputs` / `Not enough input arguments.` | identifier 应为 `MATLAB:minrhs` |

---

## §2 真值 → 方案映射（每条真值改了 P 的哪一处）

| # | 真值 | 改了 P 的哪一处 |
|---|---|---|
| T1 | U1a：MATLAB 双非法报 `feval` 错 | **P1 插入位置定为「`S` 校验之前」**（原 P1 只说"加校验"，未定序；现定死） |
| T2 | U1b：TL 现报 `IndexOutOfBounds` | **P1 覆盖范围**：这是 `fcn(A(i,j))` 以 double 作被调用物产生的错，P1 前置后自然消失，**不单独修**（原 P3「不再单独修 IndexOutOfBounds」原判成立，但依据从"次级表现"升级为"同一插入点消除"） |
| T3 | U1c：MATLAB/TL 都是 `MATLAB:math:mustBeFloat` | **P1 不动 `:11-13` 那三行**（原 `spfun.m:12` 的 id 已经正确，只改 message 语种则违反 Q1 口径 ⇒ 不改） |
| T4 | U1d：双方 `[2 0;0 3]` | **P1/P2 的验收锚点**：改后此格必须仍为 `[2 0;0 3] nnz=2` |
| T5 | U2：MATLAB 接受 char 作 fcn | **P2 由"待裁 Q2"升级为"必须支持"**（原 PLAN §4 P2 写的是"若接受则…"，现为确定项） |
| T6 | TL `feval('sqrt',4)=2`、`str2func` 可用 | **扩层判断关闭**：P2 实现路径定为「入口处 `str2func` 归一化」，**不需上游改内核、本单不拆** |
| T7 | `isa('sqrt','function_handle')=0`、`ischar('sqrt')=1`（两侧一致） | **P1 的判据写法**定为 `~isa(fcn,'function_handle') && ~ischar(fcn)`（不用 `class` 字符串比较，避免 single→double 那类多余分支） |
| T8 | U3：MATLAB `MATLAB:minrhs` vs TL `RunMat:NotEnoughInputs` | **P3 内容确定**：改 identifier 为 `MATLAB:minrhs`；门禁 `sparfun.json:557` 的期望值仍**待用户批**（我不动） |
| T9 | 门禁 abnormal 分支只判"是否报错"（§4） | **Q1 收口**：identifier 逐字对齐是**我方纪律**、不是门禁强制；message 不比对 ⇒ 不改语种。另：现状 `sparfun.json:556` 在 TL 上只会落 **WARN**（`TensorLab 接受了越界输入`），不落在 FAIL ⇒ 这解释了缺口为何没被 `FAIL=0` 拦住 |

---

## §3 修订后的实现方案（**未执行**，等解冻）

### P1 —— `fcn` 校验前置（改动位置：`toolbox\ml_sparfun_spfun\spfun.m:10` 之后、`:11` 之前）

`:10` 为空行、`:11` 起是 `if ~(strcmp(class(S), 'double') || strcmp(class(S), 'single')) … end`（`:11-13`）。
插入点 = **`:11` 之前**，即函数体第一条语句。判据按 T7：

```
if ~(isa(fcn, 'function_handle') || ischar(fcn))
    error('MATLAB:feval:argMustBeStringOrHandle', 'Function to evaluate must be a string scalar, character vector, or function_handle object.');
end
```

- identifier 逐字对齐 MATLAB（`MATLAB:feval:argMustBeStringOrHandle`）。
- message **英文等价**（不逐字中文，理由见 §4：locale 依赖）。
- 本块必须在 `:11` 之前 ⇒ 覆盖 T1/T2；且不动 `:11-13` ⇒ 满足 T3。

### P2 —— char 归一化（改动位置：P1 之后、`:15` `A = full(S);` 之前）

```
if ischar(fcn)
    fcn = str2func(fcn);
end
```

- 依据 T5（MATLAB 接受）+ T6（TL 已支撑），改动**全部留在 L7**。
- `:19-25` 的循环体 `B(i,j) = fcn(A(i,j))` **一行不改**（归一化后 handle 路径即原路径）。
- 若 `str2func` 对不存在函数名抛错，其 identifier 未取证（§5 U4）⇒ 不假定，按现行为写 FINAL。

### P3 —— 单参 identifier（改动位置：`:11` 之前、与 P1 同层，必须在 `class(fcn)` 类调用之前）

```
if nargin < 2
    error('MATLAB:minrhs', 'Not enough input arguments.');
end
```

- 依据 T8。注意：本文件目前**没有 `arguments` 块**，`nargin` 在 TL 上可用；若改用 `arguments` 块声明 `fcn, S`，则单参会在框架层报 `RunMat:NotEnoughInputs` ⇒ **两种写法都达不到 T8，必须显式 `nargin` 判**（这是本轮新增的实现约束）。
- message 英文，不逐字中文（§4）。

顺序：`P3（元数） → P1（fcn 类型） → P2（归一化） → 现有 S 类型校验 → 现有循环`。
理由：MATLAB `spfun('sqrt')` 报 `minrhs` 而非 `feval` 错 ⇒ 元数检查在最前。

---

## §4 Q1 收口：门禁到底比什么（**文件事实，原文照抄**）

读取对象：`tests\toolbox_compare.mjs`（本文件该段未被本轮任何改动触碰）

1. **异常用例的判定段**，`tests\toolbox_compare.mjs :718-728`，原文：

```
  } else if (c.kind === "abnormal") {
    if (tl.ok) {
      verdict = "WARN";
      detail = "TensorLab 接受了越界输入（未报错）";
    } else {
      detail = `TensorLab 按预期报错：${tl.error}`;
      if (!noMatlab && c.matlab && ml && ml.ok) {
        verdict = "WARN";
        detail += "；MATLAB 接受了该输入";
      }
    }
```

⇒ **abnormal 分支只判 `tl.ok` 的真假，全文没有任何 identifier / message 的相等比较**。TL 只要报错就是 PASS；只有"TL 未报错"或"MATLAB 接受而 TL 报错"才转 WARN。

2. **双方都报错时的兜底分支**，`:745-752`，原文：

```
  } else if (!tl.ok) {
    if (!noMatlab && c.matlab && ml && !ml.ok) {
      verdict = "WARN";
      detail = `双方均报错：TensorLab「${tl.error}」/ MATLAB「${ml.error}」`;
```

⇒ 同样只把两条错误原文**拼进 detail 供人读**，不做比对。

3. **两侧错误文本的采集方式不同**，`:360-365`，原文：

```
  lines.push("catch err");
  lines.push(
    errorField === "identifier"
      ? `  fprintf('ERR ${c.id} %s %s\\n', err.identifier, strrep(err.message, char(10), ' '));`
      : `  fprintf('ERR ${c.id} %s\\n', err.${errorField});`,
  );
```

调用点：TL 侧 `:387` `emitBlock(c, "message")`、MATLAB 侧 `:408` / `:602` `emitBlock(c, "identifier")`。
⇒ **TL 侧只打印 message（不含 identifier）；MATLAB 侧打印 identifier + message**。两侧错误文本天然不可逐字比较。

4. **用例侧是否声明期望值**：`tests\toolbox_cases\sparfun.json :541-559` 的 spfun 条目只有
`"name" / "compare": ["y"] / "matlab": true / "tol": 1e-12 / "normal" / "boundary" / "abnormal" / "note"`，
**没有任何 `expectError` / `errorId` / `message` 字段**（全文 19 行已读，无遗漏）。

**结论（事实级）**：

- **门禁不比对 message，也不比对 identifier**。异常用例的唯一判据是"TensorLab 报了错"。
- 因此「**message 不做逐字对齐**」不是我的裁量，而是**与门禁现状一致**（门禁根本没这个尺子）；你给的口径（identifier 逐字、message 不逐字）**不需要改动门禁即可落地**，不构成"尺子对 locale 敏感"的缺陷登记——因为**没有任何尺子在测 message**。
- 若要登记，只能登记为「**门禁对异常用例的错误内容零校验**」这一条弱覆盖（现状：错因对不对完全靠人读 detail），**这条我没权改，也不建议在本单顺手改**。
- ⚠ 附带的**真缺口**：`sparfun.json:556`（`y=spfun(1,sparse(2,2));`）在 TL 现状下走 `:719-721` 落 **WARN**，不落 FAIL ⇒ **`FAIL=0` 从来没覆盖过这个洞**。这条应写进 FINAL 的"为什么门禁没拦住"。

---

## §5 仍未取证（不猜、不假定）

| # | 问题 | 为什么不做 |
|---|---|---|
| U4 | `spfun('nosuchfn', sparse([4 0;0 9]))` 的 identifier/message（char 名不存在时） | 6 格配额已用满，未获准追加；影响 P2 的 `str2func` 错误传播形态 |
| U5 | `spfun('sqrt', sparse(2,2))`（char fcn + 全零 S）是否仍 NOERR | 同上；影响"char 校验时机"是否有额外分支 |
| U6 | `spfun(@sqrt, 'abc')` 的 message 语种在**英文 locale** 下是否变 | 需要切 MATLAB locale，非本轮范围；只影响 §4 的 message 策略论证强度 |

---

## §6 验证计划（解冻 + 改完后执行）

1. 新 exe 复跑 6 格：U1a/U1b 须为 `MATLAB:feval:argMustBeStringOrHandle`；U1c 保持 `MATLAB:math:mustBeFloat`；**U1d 必须仍为 `[2 0;0 3] nnz=2`**（T4）；**U2 必须为 `[2 0;0 3] nnz=2`**（T5）；U3 须为 `MATLAB:minrhs`。
2. 原基线 5 格（`raw\TL_spfun_before.stdout.txt`，617 B / `3C1F913C276E2EA1F181C8F09292A8FBABC83B602450E834952EB352E762EFA7` / LF 24）逐格对照：CASE1/CASE2/CASE4/CASE5 由 NOERR/IndexOutOfBounds → `feval` 错；**CASE3 `spfun(@sqrt,sparse(2,2))` 必须仍 NOERR `nnz=0`**（不能因为前置校验把合法调用弄坏）。
3. `toolbox_compare.mjs` 只跑 sparfun 模块：3 normal + 2 boundary 的数值一格不许变（`tol 1e-12`）；abnormal 两格预期由 `WARN` → `PASS`（`:556`），`:557` 仍 PASS 但 identifier 改善 ⇒ **FAIL 必须仍为 0**。
4. **不在本单动** `sparfun.json` 任何期望值（`:557` 的期望值待用户批，理由见 §3 P3）。

---

## §7 禁止与风险

- **禁止**：改 `toolbox_compare.mjs` 的判定段、改 `sparfun.json` 期望值、把 message 改成中文、动 `maxError`、动 `:19-25` 循环体。
- R1：`str2func` 在 TL 上对**匿名函数名**/带 `@` 前缀字符串的行为未取证 ⇒ P2 只归一化 `ischar`，不处理 `'@sqrt'` 形态（MATLAB 该形态亦未取证）。
- R2：P3 用 `nargin` 与本项目"可选参数一律 `arguments` 块"的纪律（`:K1`）存在**表面冲突** —— 但 `fcn, S` 是**必选**参数，`arguments` 只约束可选项，故不构成违例；此判断需你在批实现时确认一次。
- R3：本单只碰 L7 一个文件 3 处；若实现时发现需要动 `value_into_tensor` 相关面（L2），立即停手回报——按 §1.2 的探测结果，**不应发生**。

---

## §8 附件三元组（口径 B；本次新增 7 件，拷入 `raw\` 后复算一致）

| 文件 | bytes | sha256 | LF |
|---|---|---|---|
| `raw\ML_spfun_u1u3.m` | 1,613 | `409FD300C7C58687A973650222B9D0BE1B24FF14BAB7122C94C7180CCF2B3B2D` | 51 |
| `raw\ML_spfun_u1u3.stdout.txt` | 803 | `B969651A402DEFA9E44F9DC92BA59BDD182DF4808D11903747EF93E2A8D9B7BA` | 17 |
| `raw\ML_spfun_u1u3.stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 |
| `raw\TL_spfun_probe2.m` | 2,381 | `7687FDC4134C47078ADCD38585D4F6B0F862C06207B8F99BD98CDC640BF43533` | 93 |
| `raw\spfun_probe2.stdout.txt` | 745 | `183BFE9D6B5893C15BB8570D04E71C2A697B1C0206BD44164271A077291E1043` | 30 |
| `raw\spfun_probe2.stderr.txt` | 14 | `CD8A5897DFA58DBBF67AA3E97B4192418A7E01B93DF059B8E3AB6CBAC2C9B49A` | 1 |
| `raw\spfun_probe2.exit.txt` | 2 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 1 |

转引级（**本轮未复算**，沿用原样）：`.tmp\ml_spfun_truth.stdout.txt` 781 B / `6DEBABA4D0842A55825FFA5104AF62FBACCA53FFD23E8149C364DF7AA215CFAD`（runtime 采集，UTF-8）。

---

## §9 与 `PLAN.md` 的差异（哪几条被真值推翻/升级）

| PLAN.md 原内容 | 现状态 |
|---|---|
| §4 P1「加 `fcn` 类型校验」，未定插入位置 | **升级为定序**：插在 `S` 校验之前（T1） |
| §4 P2「char 作 fcn 待裁 Q2，未取证」 | **关闭为必做**（T5），且实现路径定为 `str2func` 归一化（T6） |
| §4 待裁 **Q2**（char 是否接受） | **已由真值回答：接受** ⇒ Q2 撤销 |
| §4 待裁 **Q1**（文案语种） | **收口**：门禁不比对 message（§4 原文）⇒ 用英文等价；中文逐字**不做** |
| §5 U1/U2/U3 三项待真值 | **全部关闭**（本文件 §1） |
| §7 R1「IndexOutOfBounds 属次级表现、不单独修」 | **成立且依据加强**（T2） |
