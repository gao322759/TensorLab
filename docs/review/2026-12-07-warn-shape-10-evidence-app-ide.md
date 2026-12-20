# WARN-31 A 类取证：10 条 shape mismatch（已取证 10/10）

- 作者：app-ide-lead（取证角色，**未改任何 `.m` / 用例 json**）
- 日期：2026-12-07
- 清单来源：`docs/review/2026-12-07-runner-metrics-fix-toolbox-lead.md` §11 —— `normfit` 5 + `ss2zp` 3 + `tf2zp` 2 = **10 条**
- 实跑口径
  - TensorLab：`target\artifacts\tensorlab-ac7ff940-20261207-003901.exe`（SHA-256 `AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97`）
  - MATLAB：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`
  - 两侧跑**同一份**用例代码（取自 `tests/toolbox_cases/*.json`，未改动）
  - 复现产物：`target/tmp-shape10/`（`shape.mjs`、`tl_all.m`、`ml_all.m`、`table.json`、`runs.json`）
  - 三个函数共 18 条用例全覆盖实跑，TL `exit=0`、MATLAB `exit=0`

---

## 一、10 条逐条对照

| # | 用例 | 函数 | TensorLab 形状 | MATLAB 形状 | 数值 | 差异方向 |
|---:|---|---|---|---|---|---|
| 1 | `normfit-normal-1` | normfit | `muci:1×2`、`sigmaci:1×2` | `muci:2×1`、`sigmaci:2×1` | 完全一致 | **行/列互换** |
| 2 | `normfit-normal-2` | normfit | `1×2` | `2×1` | 一致 | **行/列互换** |
| 3 | `normfit-normal-3` | normfit | `1×2` | `2×1` | 一致 | **行/列互换** |
| 4 | `normfit-boundary-4` | normfit | `1×2` | `2×1` | 一致 | **行/列互换** |
| 5 | `normfit-boundary-5` | normfit | `1×2` | `2×1` | 一致 | **行/列互换** |
| 6 | `ss2zp-normal-1` | ss2zp | `z:0×0` | `z:0×1` | 同为空 | **空数组维度退化** |
| 7 | `ss2zp-normal-2` | ss2zp | `z:0×0` | `z:0×1` | 同为空 | **空数组维度退化** |
| 8 | `ss2zp-boundary-4` | ss2zp | `z:0×0` | `z:0×1` | 同为空 | **空数组维度退化** |
| 9 | `tf2zp-normal-2` | tf2zp | `z:0×0` | `z:0×1` | 同为空 | **空数组维度退化** |
| 10 | `tf2zp-boundary-4` | tf2zp | `z:0×0` | `z:0×1` | 同为空 | **空数组维度退化** |

原始实例（可复现）：

```
normfit-normal-1  [muhat,sigmahat,muci,sigmaci]=normfit(x,0.05);   % x=[1 2 3 4 5]
  TL: muhat:1x1 sigmahat:1x1 muci:1x2 sigmaci:1x2 | muci[1.03676] muci[4.96324]
  ML: muhat:1x1 sigmahat:1x1 muci:2x1 sigmaci:2x1 | muci[1.03676] muci[4.96324]

ss2zp-normal-1  [z,p,k]=ss2zp(A,B,C,D);
  TL: z:0x0 p:2x1 k:1x1
  ML: z:0x1 p:2x1 k:1x1

tf2zp-normal-2  [z,p,k]=tf2zp([1],[1 2 1]);
  TL: z:0x0 p:2x1 k:1x1
  ML: z:0x1 p:2x1 k:1x1
```

---

## 二、按修复方向分三组（Leader 要的三类）

| 类 | 条数 | 涉及函数 | 形态 | 修法方向（只给方向，不改代码） |
|---|---:|---|---|---|
| **① 空数组维度退化** | **5** | `ss2zp`×3、`tf2zp`×2 | `0×0` vs `0×1` | 零点为空时应返回 **0×1 空列向量**，不是 `[]`。`tf2zp.m:19` 的 `z = []`（`ss2zp.m` 同源处）需改为显式 0×1 构造。**不影响数值，属形状契约** |
| **② 行/列互换（转置）** | **5** | `normfit`×5 | `1×2` vs `2×1` | 置信区间应为**列向量**。`normfit.m:17` `muci = [muhat - tc*se, muhat + tc*se]` 与 `normfit.m:20` `sigmaci = [sqrt(...), sqrt(...)]` 用的是 `,`（行拼接），MATLAB 返回列，需改为 `;` |
| **③ 广播方向反** | **0** | — | — | 本轮 10 条里**没有**这一类，不需要动 broadcast 规则 |

> 三组里两组是"同一根因 × N 条"：**修 2 处代码可清掉 10 条**（`normfit.m` 2 行 + `tf2zp.m`/`ss2zp.m` 各 1 行）。这就是你说的"同根因一次修完比逐条修划算"。

---

## 三、两条必须提前知道的副作用（否则修完 shape 会冒出新问题）

1. **`ss2zp`/`tf2zp` 的极点顺序两侧不一致**，与 shape 无关但同源同文件：
   ```
   tf2zp-normal-1  TL: p[-1 -2]   ML: p[-2 -1]
   tf2zp-normal-3  TL: p[-1 -3]   ML: p[-3 -1]
   ss2zp-normal-1  TL: p[-1 -2]   ML: p[-2 -1]
   ```
   这些用例在度量里**判 PASS**（tf2zp 只报了 2 条 shape），说明当前比对**对元素顺序不敏感**。→ **修 shape 时不要顺带改动 `p` 的排序**，否则可能把现在 PASS 的 4 条改坏。

2. **`normfit-abnormal-6`（alpha=0）不是形状问题，但两侧数值差得很大**：
   ```
   TL: sigmaci[0.34849] sigmaci[5.66911e30]
   ML: sigmaci[0]       sigmaci[Inf]
   ```
   两侧都"接受"该输入（MATLAB 返回 0/Inf，未报错），所以这是数值口径差异而非校验缺失。归 **C/另案**，不要塞进这 10 条里一起修——它需要单独判断 `alpha=0` 时是否该走极限分支。

---

## 四、结论

- **已取证 10/10**，全部为真跑，无推断。
- 差异只有两类：**空数组 0×0 vs 0×1（5 条）** 与 **置信区间行/列互换（5 条）**；**没有广播方向错误**。
- 两组各为单一根因，`normfit` 一组 5 条（`normfit.m:17/20`），`ss2zp`+`tf2zp` 一组 5 条（空零点构造）。修完应逐条复跑并给 `exit code + elapsed` 证据。
- 附带风险：修 shape 时勿动 `p` 的排序（现 4 条 PASS 依赖当前顺序口径）；`normfit-abnormal-6` 属另一类问题，不要混入。
