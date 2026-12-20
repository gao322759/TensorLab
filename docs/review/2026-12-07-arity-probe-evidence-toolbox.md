# 入参个数（arity）行为探针证据 — RunMat 缺参不拒绝 / `nargin` 可用

> 归属：**内核侧缺陷证据**（本文件只提供证据，不改 `docs/gaps.md` K 表；K 表由 numeric-core-lead 在 `TL-FIX-ARITY-K44` 中更正）
> 取证者：toolbox-lead（L7 工具箱层）｜时间：2026-12-07 03:26–03:32
> 触发原因：`TL-L7-FIX-VALIDATION-19` 里 5 条"零参调用"用例（`isenum()` 等）在 TensorLab 下**不报错**，但 MATLAB R2026a 报 `MATLAB:minrhs`。补校验时发现 `arguments` 块**拦不住缺参**，进一步发现 `nargin` 其实是可用的。

---

## 1. 结论（三句话）

1. **`arguments` 块声明为"必填"的参数，在调用时少传不会报错** —— 运行期静默按"该参数为空/未绑定"继续执行，函数体照常返回。加类型约束（`x double`）也拦不住。
2. **`nargin` 在文件函数里是可用的**（实测返回实际传入个数 `0` / `1`）。这与 `docs/gaps.md` K1「文件函数不支持 `nargin`/`varargin`/`varargout`」的表述**不一致**：至少 `nargin` 部分不成立。
3. **arity 校验是单向的**：参数**过多**会被拒绝（实测 `ss2zp` 五参调用报 `semantic function ss2zp expected 4 inputs, got 5`），参数**过少**不会。这条单向缺口让所有"少传参数"形态的 abnormal 用例在 TensorLab 下**必然假通过**。

**未测项（不做推断）**：`varargin` / `varargout` 本次**没有单测**，因此本文件**不主张**它们的可用性；K1 中这两项应保持原表述，等单独取证。

---

## 2. 证据 A：MATLAB R2026a 侧（5 个零参调用的真实行为）

脚本 `C:\Users\admin\AppData\Local\Temp\tl-probe\ml_zeroarg.m`，命令：

```
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "run('C:\Users\admin\AppData\Local\Temp\tl-probe\ml_zeroarg.m')"
```

输出（stdout 原文逐字，落盘 `target/tmp-classify/ml_zeroarg.log`；`Start-Process ... -RedirectStandardOutput` 采集，`exit=0`）：

```
--- isenum() ---
  REJECTED  identifier=MATLAB:minrhs
  message=输入参数的数目不足。
  with 1 arg (42):
    ACCEPTED  -> false
--- isjava() ---
  REJECTED  identifier=MATLAB:minrhs
  message=输入参数的数目不足。
  with 1 arg (42):
    ACCEPTED  -> false
--- iscom() ---
  REJECTED  identifier=MATLAB:minrhs
  message=输入参数的数目不足。
  with 1 arg (42):
    ACCEPTED  -> false
--- isinterface() ---
  REJECTED  identifier=MATLAB:minrhs
  message=输入参数的数目不足。
  with 1 arg (42):
    ACCEPTED  -> false
--- istabular() ---
  REJECTED  identifier=MATLAB:minrhs
  message=输入参数的数目不足。
  with 1 arg (42):
    ACCEPTED  -> false
```

即：**5 个函数全部拒绝零参调用（`MATLAB:minrhs`），且都接受 1 个参数并返回 `false`**。

---

## 3. 证据 B：TensorLab 侧 arity 探针（3 个最小用例）

脚本 `target/tmp-classify/probe_arity.m`（脚本 + 3 个局部函数），命令与输出：

```
target\debug\tensorlab.exe run target\tmp-classify\probe_arity.m --timeout-ms 120000     # exit 0
```

```
f_nargin()      ACCEPTED -> 0.00000  (nargin 可用)
f_nargin(5)     ACCEPTED -> 1.
f_typed()       ACCEPTED -> 1.  (类型约束不拦缺参)
f_req()         ACCEPTED -> 1.
```

被测的三个局部函数（`probe_arity.m` 原文）：

```matlab
function y = f_nargin(x)
    y = nargin;              % 实测：0 参调用返回 0，1 参调用返回 1
end

function y = f_typed(x)
    arguments
        x double             % 类型约束
    end
    y = 1;                   % 实测：0 参调用仍返回 1（没报错）
end

function y = f_req(x)
    arguments
        x                     % 必填声明
    end
    y = 1;                   % 实测：0 参调用仍返回 1（没报错）
end
```

日志：`target/tmp-classify/probe_arity.log`。

---

## 4. 证据 C：arity 单向性（过多会拒绝、过少不会）

| 方向 | 实测 | 出处 |
|---|---|---|
| 参数**过多** → 拒绝 | `TensorLab 按预期报错：semantic function ss2zp expected 4 inputs, got 5` | `target/tmp-classify/after1/results.json` 中 `ss2zp-abnormal-7`（用例 `[z,p,k]=ss2zp(A,B,C,D,1)`） |
| 参数**过少** → 静默执行 | 见证据 B 的 `f_req()` / `f_typed()` | `target/tmp-classify/probe_arity.log` |
| 参数**过少** → 真实函数同样静默 | `isenum()` / `isjava()` / `iscom()` / `isinterface()` / `istabular()` 全部 `ACCEPTED -> 0` | `target/tmp-classify/probe_v19a.log`（修前） |

---

## 5. L7 侧的可行动作：`nargin` 守卫（已在这 5 个函数上落地并验证）

修法（以 `toolbox/ml_datatypes_isenum/isenum.m` 为例，另 4 个文件同构）：

```matlab
    arguments
        x
    end
    if nargin < 1
        error('isenum:minrhs', 'not enough input arguments');
    end
    tf = false;
```

**修前/修后（TensorLab 实跑，`target/tmp-classify/probe_v19a.log` 与 `probe_v19a_3.log`）**：

| 调用 | 修前 | 修后 |
|---|---|---|
| `isenum()` | ACCEPTED -> 0（假通过） | **REJECTED -> not enough input arguments** |
| `isjava()` | ACCEPTED -> 0 | **REJECTED** |
| `iscom()` | ACCEPTED -> 0 | **REJECTED** |
| `isinterface()` | ACCEPTED -> 0 | **REJECTED** |
| `istabular()` | ACCEPTED -> 0 | **REJECTED** |
| `isenum(42)` / `isjava(42)` / `istabular(42)` | 0 | 0（**1 参行为不变**） |

**runner 判定（`node tests/toolbox_compare.mjs --only-fn isenum,isjava,iscom,isinterface,istabular --timeout 90`）**：

| | 用例 | passed | failed | warn | timeout | crash |
|---|---|---|---|---|---|---|
| 修前（03:26 首跑，只加了 `arguments` 块） | 35 | 30 | 0 | **5** | 0 | 0 |
| 修后（03:29 加 `nargin` 守卫） | 35 | **35** | 0 | **0** | 0 | 0 |

trace：`run-trace-20261207-032631.*`（修前）/ `run-trace-20261207-032930.*`（修后）；results 快照 `target/tmp-classify/v19-a/`、`v19-a2/`。

**定性（必须分两层读，勿混）**：
- **L7 侧**：`nargin` 守卫是**合法且正确**的做法（`nargin` 确实可用），35/35 PASS 是真比对出来的，不是弱断言。
- **但根因没修**：任何 `toolbox/**/*.m` 只要不写 `nargin` 守卫，就仍会在"少传参数"时静默执行 —— 即 **K44 不修，整个 abnormal 面的可信度都悬着**；L7 只是逐个函数打补丁。

---

## 6. 影响面（量化，供排期用）

以度量修复后的 2,129 用例口径统计（`target/tmp-classify/after/chunk-*.json` 合并，脚本 `target/tmp-classify/scan_accepts.mjs`，输出 `scan_accepts.txt`）：

| 项 | 数量 |
|---|---|
| 全部 WARN | 199 |
| 其中 detail = "TensorLab 接受了越界输入（未报错）" | **110** |
| 其中形态为"零参调用" | 5（本次已修，见 §5） |
| 其中形态含"空矩阵入参" / "含字面标量入参" | 7 / 51 |
| 其余（结构/字符串/越界数值等） | 47 |

**关键判断**：这 110 条都属于"TL 静默接受非法输入"，其中**只有 5 条是"缺参"形态**；其余 105 条是**缺值域/结构校验**（不是 arity 问题，K44 修了也不会自动消失）。因此：
- **K44 修复**（内核侧）能一次性消灭"缺参假通过"这一类，但消灭不了那 105 条；
- **那 105 条**要靠 L7 逐函数补校验（`TL-L7-FIX-VALIDATION-19` 的 18 条 + `TL-L7-FIX-WARN-31` 的用例错分诊），不在 K44 的收益里。

> 注意：该 110 条统计取自 26FAIL 修复**之前**的快照，`freqs-abnormal-6/7` 等个别条目此后已变化（`freqs-abnormal-7` 已 PASS）；数量级与形态分布不受影响。

---

## 7. 给内核侧的最小复现（可直接搬进 canary）

```matlab
% 期望：f_req() 报 "not enough input arguments"；实测：静默返回 1
y1 = f_req();

function y = f_req(x)
    arguments
        x
    end
    y = 1;
end
```

```matlab
% 期望：nargin 在文件函数不可用（K1 原表述）；实测：可用，返回实际传入个数
y0 = f_nargin();      % -> 0
y1 = f_nargin(5);     % -> 1

function y = f_nargin(x)
    y = nargin;
end
```

建议 canary 名：`k44_fewer_args_than_declared_is_not_rejected`、`k1_nargin_is_available_in_file_functions`。

---

## 8. 证据文件索引

| 文件 | 内容 |
|---|---|
| `target/tmp-classify/probe_arity.m` / `.log` | §3 三例 arity 探针（脚本 + 局部函数） |
| `target/tmp-classify/probe_v19a.m` / `probe_v19a.log` / `probe_v19a_3.log` | 5 个真实函数零参调用修前/修后 |
| `C:\Users\admin\AppData\Local\Temp\tl-probe\ml_zeroarg.m` | §2 MATLAB 侧 5 例（`MATLAB:minrhs`） |
| `target/tmp-classify/v19-a{,_2}/results.json` | runner 修前 30/5 与修后 35/0 的逐例快照 |
| `target/toolbox-tests/run-trace-20261207-032631.*` / `-032930.*` | 两次复跑的逐函数 exit/elapsed |
| `target/tmp-classify/scan_accepts.mjs` / `scan_accepts.txt` | §6 影响面统计 |
