# K44 输入侧 44 条 → MATLAB 产品线归属（`which -all` 实测）

> 产出于 2026-12-07 06:2x，用途：决定 `TL-FIX-ARITY-K44` 的「本轮可修 N / V2.0 域 M」。
> 判定规则（leader 2026-12-07 06:03 裁）：**按 MATLAB 产品线判归属，不按仓库目录判**——
> 否则任何被仓库放错目录的基础函数都会被静默划进 V2.0。

## 1. 采集方法与原文

- 入口：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`（**免提权**；`bin\matlab.exe` 的 manifest 要求提权，直接调会 `EACCES`）。
- 命令：`spawnSync(ML, ["-sd", "C:\\Users\\Public\\k2ml", "-batch", "which_all"], {encoding:null})` → `status=0`。
- 脚本：`C:\Users\Public\k2ml\which_all.m`（`which(f,'-all')` + `nargout(f)`，`fopen(...,'w','n','UTF-8')` 自写文件）。
- 产物：`C:\Users\Public\k2ml\which_all.txt`（2,694 B）。**取每个函数的第 1 行主命中**；
  `-all` 的后续行是同名遮蔽/类方法/GPU 变体，实测未展开（见 §5 局限）。

## 2. 按产品线重排（44 条求和 = 44）

| 产品线（MATLAB 自报路径段） | 函数 | 条数 | 归属 |
|---|---|---|---|
| `toolbox\control\ctrlobsolete\` + `shared\controllib\engine\@DynamicSystem\` | d2c, d2d | 10 | V2.0（Control System Toolbox） |
| `toolbox\control\ctrldesign\@ss\kalman.m` | kalman | 5 | V2.0（Control） |
| `toolbox\signal\signal\` | kaiserord(5), findpeaks(2), dct(1), idct(1), kaiser(1), rectwin(1) | 11 | V2.0（Signal Processing） |
| `toolbox\stats\stats\` | mle(5), anova1(1), kruskalwallis(1), zscore(1) | 8 | V2.0（Statistics and ML） |
| `toolbox\globaloptim\globaloptim\particleswarm.m` | particleswarm | 4 | V2.0（Global Optimization） |
| **`toolbox\matlab\optimfun\optimfun\optimget.m`** | **optimget** | **4** | **基础 MATLAB ⇒ 本轮可修** |
| `toolbox\images\images\imcrop.m` | imcrop | 1 | V2.0（Image Processing） |
| **`toolbox\matlab\datafun\convn.m`** | **convn** | **1** | **基础 MATLAB ⇒ 本轮可修** |
| **合计** | | **44** | **本轮可修 N = 5 ／ V2.0 域 M = 39** |

## 3. 与按仓库路径判定的差异（两条，都是"仓库路径骗人"）

| 函数 | 仓库路径 | MATLAB 产品线 | 判法差异后果 |
|---|---|---|---|
| `convn` | `toolbox/signal/convn.m` | `toolbox/matlab/datafun/convn.m` | 按仓库 → V2.0（错）；按产品线 → 本轮可修 |
| `optimget` | `toolbox/optim_extra/optimget.m` | `toolbox/matlab/optimfun/optimfun/optimget.m` | 按仓库 → V2.0（错）；按产品线 → 本轮可修 |

⇒ 结论修正：**此前"44 条没有一条落在基础 MATLAB"的说法是"按仓库路径"得出的，被 `which` 推翻**。
真实分布是 **N=5 / M=39**（不是 N=1 / M=43）。
`optimget` 这 4 条尤须注意：它是**基础产品**函数，而 `TL-L7-OPTIMGET-FIELD` 已被 leader 取消，
所以这 4 条的修复应并入 K44 的"输入侧非法值拦截"，**不能因为"属 Optimization Toolbox"就丢进 V2.0**。

## 4. `which` 附带取到的 `nargout` 上界（K44 B 节可参考）

| 函数 | nargout | 备注 |
|---|---|---|
| d2c / d2d / mle | 2 | |
| kaiserord / findpeaks | 4 | |
| anova1 / kruskalwallis / zscore | 3 | |
| kalman | 6 | |
| particleswarm | 5 | |
| imcrop | **-1** | 变长输出（`varargout`）—— **负数是有意义的值**，不是异常/0 |
| 其余（dct/idct/kaiser/rectwin/convn/optimget） | 1 | `convn`/`optimget` 恒 1 输出 |
| **allmargin** | **1**（单输出 struct） | platform 探针已确认；即 6a 判定的依据 |

## 5. 局限（必须随表一起读）

1. **只取主命中**：`-all` 返回多行时（如 `dct` 首行是 `images\images\private\dct.m`，第二行才是 `signal\signal\dct.m`）**遮蔽关系未展开**。
   `dct`/`idct` 的"产品线"标注以主命中为准，但**实际被调用的可能是 private 版本**——若后续要精确到"TL 该对齐哪个实现"，需单独核。
2. **`d2c`/`d2d` 的主命中是 `ctrlobsolete`**（已废弃目录）+ `shared\controllib\engine\@DynamicSystem\` 方法。
   归属 Control 无疑，但**对齐对象应取 `@DynamicSystem` 的方法实现，而不是 obsolete 那份**。
3. `nargout` 是**当前安装版本**的值；跨版本可能变化，引用时须注明 R2026a。
4. 本表**只回答归属**，不判因。判因沿用 K2 分诊的六桶（该 44 条判因 = "实现侧：参数该拦没拦"）。
