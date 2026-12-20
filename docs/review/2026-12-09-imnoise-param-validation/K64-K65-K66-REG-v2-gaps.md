# K64 / K65 / K66 —— gaps.md 追加条目（可直接粘贴版）

> 供 platform-eng-lead 原样贴入 `gaps.md`；每条为一段 Markdown 列表，无表格。
> 证据等级：**全部「toolbox-lead 自报级，platform 未复算」**。
> 载体：`docs\review\2026-12-09-imnoise-param-validation\EVIDENCE.md` §13.5（36,368 B / LF 434 / CR 0 / `5433E5B6EA8C1098D80A83F2A62F45CF8A9C04B4842CBA26850BA81AD31D134E`）
> 被测 exe：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe`（180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`）

---

## K64 — `error` 无冒号 identifier 的形态差

- **现象**：`error('bareid','boom')` 两侧形态不同。MATLAB 退化为「无 identifier 的报错且丢弃第二个实参」；TensorLab 由 compat 门显式拒绝。按 K61 属可观察差异、不判 FAIL，但必须登记。
- **最小复现（可粘贴）**：
  ```matlab
  try
    error('bareid', 'boom');
    fprintf('  NOERR unexpected\n');
  catch e
    fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
  end
  ```
- **两侧逐字**：MATLAB R2026a ⇒ `ERR id=`（**空串**）/ `msg=bareid`（`'boom'` 被丢弃，未出现在 message 中）；TensorLab ⇒ `ERR id=RunMat:compatibility:ErrorUnqualifiedIdentifierExtension` / `msg=error: Treating an unqualified leading token as an error identifier is a RunMat extension; enable runmat compatibility mode to use it`。判读方式为 `catch` 内 `fprintf` 打印 `e.identifier` / `e.message`，非肉眼。
- **证据锚点（toolbox-lead 自报级，platform 未复算）**：`.tmp\imnoise\ML_imnoise_tail5.m` 1,335 B / `F8E633828A9678878484AEAA9121A3D2F43492B8686B125FFAD0E36EADF477C2` / LF 45 / CR 0；`.tmp\imnoise\ML_imnoise_tail5.stdout.bin` 489 B / `7974405C5CC86D15C1CD690B3EF508DBB5199C54EE46D290FBE6A9B2F2842139` / LF 14 / CR 14（CRLF，UTF-8，首 4 字节 `47 31 20 75`）；`.tmp\imnoise\ML_imnoise_tail5.stderr.bin` 0 B / `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`；`.tmp\imnoise\TL_imnoise_tail.m` 1,571 B / `64017F3A04E9A747D8CCAB486EC6FDB377EED081E42D3E8BB6086F7257B36848` / LF 53 / CR 0；`.tmp\streams\imnoise_tail.stdout.txt` 717 B / `B10603A6BBC92008CBD186009CC4B6E9F9A2A5F5C1E66564B500C73643DD6F71` / LF 17 / CR 0；`.tmp\streams\imnoise_tail.stderr.txt` 15 B / `57E56BB635D575864515748ADE305827ABB6E7957B194AFFC809381C2E590917` / LF 1 / CR 0（内容为 `[VM …ms]` 前缀）；`.tmp\streams\imnoise_tail.exit.txt` 2 B / `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA`。
- **边界**：会发生 ⇒ m 内 `try/catch` 读取、`error` 第一实参不含冒号。不会发生 ⇒ 第一实参带冒号（`error('a:b','msg')` 的 `e.identifier` 原样保留为 `a:b`）；**未捕获逃逸到 CLI 时 CLI 不打印 identifier**（n=1 实测 `.tmp\imnoise\TL_ns_uncaught.m` 29 B / LF 1 / `FA0D8731F96034FE539238008004C53717E1CE4C3FAB39A31B2A4206250EBA72`），故 CLI 通道**既不能证有也不能证无**，不可作验收方式；两次 MATLAB `-batch` 的 exit code **未采集**，不补 0。

---

## K65 — TL 内部口径矛盾（compat 门拒无冒号 id ⇔ 内核吐无冒号 id）

- **现象**：同一运行时内，compat 门拒绝无冒号 identifier（见 K64 的 TensorLab 输出），而内核在整型与双精度混合运算路径直接产出无命名空间 identifier `plus`。两处口径不一致。
- **最小复现（可粘贴）**：
  ```matlab
  try
    v = uint8([1 2]) + [0.5 0.5];
    fprintf('  NOERR class=%s vals=%.17g %.17g\n', class(v), double(v(1)), double(v(2)));
  catch e
    fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
  end
  ```
- **两侧逐字**：MATLAB R2026a ⇒ id `MATLAB:mixedClasses` / msg `整数只能与同类的整数或双精度标量值组合使用。`；TensorLab ⇒ id **`plus`（无命名空间）** / msg `integer arrays can only be combined with scalar double values`。矛盾成立方式为「本条 TensorLab 输出」与「K64 的 TensorLab 输出」并列，一处拒绝无冒号、一处产出无冒号。
- **证据锚点（toolbox-lead 自报级，platform 未复算）**：同 K64 的 7 件（G1 与 K64 的 G5 在同一脚本、同一次执行内产出；文件名、bytes、sha256、LF/CR 见 K64 条）。
- **边界**：会发生 ⇒ **仅 m 内 `catch` 可见的原始串**。不会发生 ⇒ 逃逸到会话边界后被重写：`third_party\runmat\runmat-core\src\session\compile.rs:1275-1283` 的 `normalize_error_namespace` 只切第一段冒号前、suffix 原样保留，`session\run.rs:1540-1543` 每次上层 run 都调用 ⇒ **CLI 侧看到的是 `RunMat:plus`，裸 `plus` 不可能从 CLI 复现**，故「m 内 `catch`」是唯一复现方式。附注（不作本条证据）：本条**不是**内核数值缺陷——`uint8([1 2]) + 0.5` 两侧同为 `NOERR class=uint8 vals=2 3`；按 K61 视角 identifier 不同本身即可观察差异，故两侧「都拒」**不得**写成「行为一致」。

---

## K66 — `arguments` 声明层拒 char（全局面）

- **现象**：`arguments` 中声明为 `double` 的形参，在**进入函数体之前**就把 char 实参拒掉；MATLAB 则把 char 隐式转成数值接受。凡「形参声明为数值类 + MATLAB 允许 char 隐式转数值」的函数族都命中，故按全局缺口登记。
- **最小复现（可粘贴）**：
  ```matlab
  A0 = reshape(uint8(0:15), 4, 4);
  Ad = double(A0) / 255;
  try
    J = imnoise(Ad, 'gaussian', 'a');
    fprintf('  NOERR class=%s size=%s\n', class(J), mat2str(size(J)));
  catch e
    fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
  end
  ```
- **两侧逐字**：MATLAB R2026a ⇒ `NOERR class=double size=[4 4]`（`'a'` 被隐式转为 `97`；判读方式为 `class(J)` 与 `mat2str(size(J))` 打印，非肉眼）；TensorLab ⇒ `ERR id=RunMat:ArgumentValidationClass` / `msg=Function 'imnoise' argument #3 failed class validation (expected double)`。
- **证据锚点（toolbox-lead 自报级，platform 未复算）**：同 K64 的 7 件（G4 与 K64 的 G5 在同一脚本、同一次执行内产出）。
- **边界**：会发生 ⇒ 形参在 `arguments` 中声明为具体数值类、实参为 char、且该函数在 MATLAB 中允许 char 隐式转数值。不会发生 ⇒ 形参未声明 class，或 MATLAB 本身也拒 char 的函数。
- **必须原样收录的一句**：该层（`arguments`/签名校验层）**不调用**共享转换入口 ⇒ `TL-L2-CHAR-IMPLICIT-CONV-FIX` **改好了也不会让这些函数变通**，属**假修复**风险；「放开形参 class」属该函数**自身签名校验**，与「char→double 转换器」必须**分开记**。
- **交叉引用**：与 **K63**（`overflow: Saturate` 缺少适用边界的显式声明）为同一病根的两头，分开登记但须互相看见。同族先例 `fitdist` 的 `map_err(|_| …)` 把入口错误常量替换，同样属「改动须落到该点自身，不能指望共享入口」。

---

## 附：三元组与未采集项

- 本文件 = 见提交消息中的实数三元组（提交时现算，不写在文件内部以免自指）。
- `EVIDENCE.md`（§13.5 载体）= 36,368 B / LF 434 / CR 0 / `5433E5B6EA8C1098D80A83F2A62F45CF8A9C04B4842CBA26850BA81AD31D134E`。
- **未采集（不补 0）**：两次 MATLAB `-batch` 的进程 exit code（`$p.ExitCode` 读空）。
- **stderr 15 B 说明**：`[VM 3066.0 ms]` = 4 + 4 位耗时 + `.` + 1 + ` ms]` + LF = 15 B，即 4 位耗时，不是误差；整行字节不可作 identifier/message 判据（位数随耗时漂移），只能作「是否 0 B」二值与剥离前缀后比 message。
