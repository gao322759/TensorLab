# 探针陷阱：**"没输出" ≠ "通过"**

适用：任何用 `tensorlab run` / `tl run` / MATLAB `-batch` 跑单条用例做取证、对拍、验收的场合。
归属：`toolbox-lead` 2026-12-07 提出（Leader 12:39 要求单独成文）。

本文件存在的唯一理由：**同一类病在我们这里已经犯过两次，两次都差点把"根本没跑到"记成"跑过去了没报错"。**

---

## 1. 两次事故（都是同一个病）

### 事故 1：`tl run <函数文件>.m` —— 只定义、不执行

- 现象：把被测对象的**函数定义文件**直接 `tl run f.m`。文件里只有 `function y = f(x)`，没有顶层调用。
- 结果：**exit 0、零输出**。表面上"没报错"，被记成"这条用例通过了"。
- 实际：**一行用户代码都没执行**。这是"只定义不执行 = exit 0 零输出"的经典假绿（K44 04:27 记录在案）。
- 相关变体：REPL 里调用会**打印错误但 exit=0** ⇒ **判据必须是错误文本，不是退出码**。

### 事故 2：用例语句跑完了、但没打哨兵

- 现象：用"没有 error 行"当通过判据，而脚本可能在 setup 阶段就抛了（被吞）、或被 runner 提前截断（`exit=124` TIMEOUT / CRASH）。
- 结果：和事故 1 一模一样的输出形态（零 error 行），结论却相反。
- 对策：**末尾打哨兵 `__CASE_END__`，没有哨兵就不算通过**。2026-12-07「16 条非 arity 缺口」全部 16 条 TL 侧判据都靠它（见 `docs/review/2026-12-07-nonarity-16-validation-gaps.md` §1）。

### 事故 3：**探针/驱动自己抛错，看着像被测对象抛错**（2026-12-07 16:4x 实撞）

- 现象：TL 探针脚本用 `sprintf('%g ', y(:))` 打印结果，当 `y` **为空**（`numel(y)==0`）时 TL 抛 `RunMat:sprintf:Error: not enough input arguments for format specifier`；探针里又用 `try ... catch e; fprintf('… err id=[%s] msg=[%s]', e.identifier, e.message)` 包住整段 ⇒ 输出形态与「convn 自己报错」**一模一样**。
- 后果：第一版记录把 `AEMPTY_FULL` / `SCALAR_BEMPTY_FULL` 等 4 条记成「TL 报 `RunMat:sprintf:Error`（疑似实现缺陷）」——**实际被测函数返回正常，报错的是打印代码**。若照此下结论，会凭空造出一个「实现缺陷」。
- 判别法与对策：
  1. **报错 identifier 的归属**：`RunMat:sprintf:*`、`RunMat:disp:*`、`fprintf` 一类命名空间属于**驱动/格式化层**，不是被测函数；出现即先怀疑探针。
  2. **打印前先判空/判长度**：`if numel(y) > 0, vs = sprintf('%g ', y(:)); else vs = ''; end`（MATLAB 侧 `sprintf` 对空参返回空串，**不会**报错，所以这一坑只在 TL 侧暴露——**两侧行为不对称的镜像脚本本身就是伪证据源**）。
  3. **把「算」与「打印」分开记录**：size/numel 用 `fprintf('%d')` 直接打整数，**不要**让格式化函数成为唯一的输出通道。
- 根治口径：**探针脚本自己也要被审**。凡「探针报错」与「被测报错」在输出上无法区分，该探针的一切结论都作废重采。

---

## 2. 判据清单（照抄即可）

| # | 必须区分 | 判据 | 反例 |
|---|---|---|---|
| 1 | **跑过去了没报错** vs **根本没跑到** | 被试语句**之后**打印的唯一哨兵 `__CASE_END__` 必须出现在输出里 | "输出里没有 error 行" |
| 2 | **用例自己的报错** vs **探针/驱动的报错** | 只认 `ERR <identifier> <message>` 行协议或 `__CASE_END__` 之后的行为；驱动侧异常单独记 | 把 MATLAB 驱动脚本的语法错当成"被测函数报错" |
| 3 | **exit code** vs **行为** | `exit=0` 不能证明成功；`exit≠0` 也不能证明是被测函数报错 | 只看 `$?` |
| 4 | 输出**完整** vs **被截断** | TL 侧走 `ProcessStartInfo` + UTF-8 原始字节；MATLAB 侧走 `fopen(...,'w','n','UTF-8')` 落盘 | `RedirectStandardOutput` 长输出截断；`*>` 写成 UTF-16 |
| 5 | 函数**被定义** vs **被调用** | 探针脚本必须是"setup + 调用 + 哨兵"，**不得**直接 `run` 一个只有 `function` 定义的文件 | `tl run toolbox/xxx/f.m` |

> 一句话：**判据要能回答"这一行到底执行了吗"，而不是"这一行报错了吗"。**

---

## 3. 可复制片段

### 3.1 TL（TensorLab）探针 `.m` 模板

每个用例一个文件，三行固定结构，**哨兵必须是最后一句**：

```matlab
% 1) setup（与用例 setup 逐字一致）
sys = ss([-1 0;0 -2],[1;1],[1 0],0); Q = eye(2); R = 1;
% 2) 被试语句（与用例 code 逐字一致，不要改写、不要加 try/catch）
[L,P] = kalman(sys,Q,R);
% 3) 哨兵：只要它出现，就证明第 2 段至少被执行到了
disp('__CASE_END__');
```

**不要**给被试语句包 `try/catch`：我们要看的就是它**原始的**报错/静默行为。

### 3.2 PowerShell 调 TL 并取 UTF-8 原始字节

```powershell
$exe = 'F:\软件开发\TensorLab\target\artifacts\tensorlab-k44-e274fd2d-20261207-112909.exe'
$p = Join-Path $env:TEMP 'probe\case01.m'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $exe
$psi.Arguments = "run `"$p`""
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.UseShellExecute = $false
$psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
$psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
$proc = [System.Diagnostics.Process]::Start($psi)
$stdout = $proc.StandardOutput.ReadToEnd()
$stderr = $proc.StandardError.ReadToEnd()
$proc.WaitForExit()
$rc = $proc.ExitCode
$all = ($stdout + $stderr) -replace "`r", ''
# 双判据：哨兵 + 报错文本，两者都要记
$hasSentinel = $all.Contains('__CASE_END__')
$errLine = ($all -split "`n" | Where-Object { $_ -match 'Error|错误' } | Select-Object -First 1)
"rc=$rc sentinel=$hasSentinel err=" + ($errLine -replace '^\s+|\s+$','')
```

> **结论写法**：`rc=0 且 sentinel=True 且无 err` ⇒ **真的跑过去了**；`rc=0 但 sentinel=False` ⇒ **假绿，必须重做探针**。

### 3.3 MATLAB `-batch` 真值采集（避免驱动脚本自己出错）

```matlab
% na_truth.m —— 逐条跑，try/catch 打 identifier 与 message，落 UTF-8 文件
d = 'C:\Users\admin\AppData\Local\Temp\tl-probe\nonarity';
files = {'c01.m','c02.m'};
fid = fopen(fullfile(d,'ml_result.txt'), 'w', 'n', 'UTF-8');
for k = 1:numel(files)
    fprintf(fid, '=== %s ===\n', files{k});
    try
        evalc('run(fullfile(d, files{k}));');   % evalc 抑制回显，异常照样冒出来
        fprintf(fid, 'OK\n');
    catch err
        fprintf(fid, 'IDENT: %s\n', err.identifier);
        fprintf(fid, 'MSG: %s\n', err.message);
    end
end
fclose(fid);
```

**已知坑（不要再踩）**：

- `ids = {IDS}` 再被 `.Replace('{IDS}', …)` 吃掉花括号 ⇒ `ids` 变 char ⇒ `ids{k}` 报"类型为 char 的变量不支持使用花括号进行索引"。改成逐行构造 cell。
- `['a','b']` 是 **char 拼接**（得到 `ab`），不是 1×2 cell；要 `{'a','b'}`。
- 无分号的 `ids = {...}` 会回显并淹没输出 ⇒ **必须加分号**。
- `RedirectStandardOutput` 在长输出下会截断 ⇒ 用 MATLAB 内部 `fopen(...,'UTF-8')` 落盘。
- `sprintf('%g ', y(:))` 在 TL 侧对**空**矩阵抛 `RunMat:sprintf:Error`（MATLAB 侧返回空串，不报错）⇒ 打印前必须 `numel(y) > 0` 守卫，否则探针自己的异常会被记成被测函数的异常（事故 3）。

---

## 4. 与本文件的交叉引用

- 事故 1 的完整记录：`docs/gaps.md` K44 行（"04:27 探针属调用形态陷阱"）。
- 事故 2 的实战：`docs/review/2026-12-07-nonarity-16-validation-gaps.md` §1（16 条 TL 侧判据）、§11（边界）。
- 事故 3 的实战：`docs/review/2026-12-07-convn-abnormal6.md` §3.4（`convn` 空操作数语义修复，13 例探针逐例对照）。
- 报告行协议（`ERR <id> <msg>`，多行 message 会被切碎）：`tests/toolbox_compare.mjs` 的 `fprintf('ERR %s %s\n', …)` —— 这也是一处"输出形态会骗人"的地方。
