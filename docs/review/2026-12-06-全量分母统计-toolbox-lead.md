# 全量分母统计（除硬件驱动外的 MATLAB R2026a 函数规模）

- 作者：toolbox-lead
- 日期：2026-12-06
- 状态：Leader 已裁决（分母取 15,823；Base 保持 2,214 不动；边界 9 组保留、排序最后批次）
- 性质：**只读实测**。未修改 `docs/parity-base-matlab.md`，未新建/修改 parity 清单，未运行 cargo、未编译。
- 用途：作为「完全对齐 MATLAB R2026a」范围裁决的分母输入，以及后续批次划分依据。

---

## 1. 结论摘要（先看这三个数）

| 指标 | 数值 | 说明 |
|---|---:|---|
| Base MATLAB 分母（已知） | **2,214** | §四 逐函数明细行；口径不变，本文件不改它 |
| **除硬件驱动后全量唯一函数名** | **15,823** | 采用值，即本轮裁决后「完全对齐」的主进度分母 |
| 硬件驱动类被排除 | **240** | 唯一函数名 240 / 磁盘 `.m` 文件 253 |

补充：磁盘 `.m` 口径下，`toolbox/**` 全部唯一函数名为 **16,059**（17,318 个 `.m` 文件）。

> **必须随数引用的一句声明**：以上 16,059 / 15,823 / 240 均为 **`.m` 文件口径**，`builtin` 不在磁盘上、未被计入，`+package` 与 `@class` 目录按 §1.2 规则排除。因此 16,059 是**下限**，不是"全量真数"；Base 2,214 里约有 **504** 个是 builtin / 类方法（2,214 − 1,710）。任何引用不得省略本句。

---

## 2. 口径定义（与 `docs/parity-base-matlab.md` §1.2 同源）

根目录：`D:\Program Files\MATLAB\R2026a\toolbox`（R2026a，26.1.0.3203278）。

计数单位：磁盘上 `*.m` 文件 → 文件名去扩展名即函数名 → 按小写化后去重得唯一名。

排除项（逐项给出实测排除数量）：

| 排除项 | 规则 | 排除文件数 |
|---|---|---:|
| `Contents.m` | 文件名等值忽略大小写 | 411 |
| `private/` | 路径中任一层目录名为 `private` | 4,910 |
| `examples/` | 路径中任一层目录名为 `examples` | 154 |
| `helptools/` | 路径中任一层目录名为 `helptools` | 300 |
| `+package/` | 路径中任一层目录名以 `+` 开头 | 80,115 |
| `@class/` | 路径中任一层目录名以 `@` 开头 | 11,090 |
| 合计排除 | — | 96,980 |

> 拆分脚注：`+package` 与 `@class` 的归属按「路径中只要出现 `+` 目录即归 `+pkg`，否则再判 `@`」判定（`+` 优先）；若改成「最内层目录优先」，两者会得到 59,285 / 31,920 的不同拆分，但**合计恒为 91,205**，不影响去重结果。复现时以合计为准。

四个明确回答（Leader 提问项）：

1. **builtin 是否计入**：**不计入**。builtin 无 `.m` 源文件，磁盘枚举拿不到；本统计是文件口径下限。Base 侧的 builtin 由 §1.3 的 TOC 探针补足（2214 − 1710 ≈ 504）。
2. **`+package` 下的类方法**：**排除**。共 80,115 个 `.m` 文件，占全部 114,298 个 `.m` 文件的 70%，若计入会完全改变口径，且与 §1.2 不一致。
3. **`private/`**：**排除**（4,910 个）。`private` 函数不是可调用 API。
4. **大小写变体**：按**小写化唯一名**去重（与 MATLAB 在 Windows 上文件名不区分大小写一致）。实测**组内 0 处大小写变体**——各组 case-sensitive 与 case-insensitive 唯一数完全相同；`addPath`/`addpath` 的问题是 parity 文档层的变体误列，不涉及文件系统。
> **【K82 订正 2026-12-11 platform-eng】** 上一条括号里的依据要**分层**：**Windows 文件系统**确实不区分大小写（此半句成立）；但**MATLAB 语言层的调用名是完全大小写敏感的**（实测 `CONVN(...)` 报 `MATLAB:UndefinedFunction`，尽管 `exist('CONVN')=2`）。⇒「按小写化唯一名去重」只能作为**记账口径**，**不能**写成「与 MATLAB 语义一致」。旧句原样保留，订正见 `docs/gaps.md` K82。

**自校验（本统计可信度的关键证据）**：按上述规则，`toolbox/matlab` 组得 **1,710** 个唯一函数名，与 `docs/parity-base-matlab.md` §1.2「排除后 `.m` 行 1717 / 去重后函数名 **1710**」**完全吻合**。说明本统计与 2214 分母同源，不是另起口径。

---

## 3. 三个数字的推导

```
全部 .m 文件（toolbox/**）                    114,298
 − Contents / private / examples / helptools / +pkg / @class    −96,980
 = 纳入统计的 .m 文件                          17,318
 → 小写化去重后唯一函数名                        16,059   ← 全量（.m 口径下限）
 − 仅存在于严格硬件驱动 7 组的唯一名                −236
 = 除硬件驱动后全量唯一名                        15,823   ← 采用分母
```

严格硬件驱动 7 组共 **240** 个唯一名 / **253** 个 `.m` 文件；其中 4 个名字在非硬件组中也存在（见 §5），故去重时实际只减掉 236 个。

---

## 4. 按工具箱子表（唯一函数名，121 组全量）

排序：唯一函数名降序。注意「文件数 ≥ 唯一数」表示组内存在同名文件（多为 `private`/条件编译副本之外的重复实现）。

| # | 工具箱（`toolbox/<name>`） | `.m` 文件数 | 唯一函数名 |
|---:|---|---:|---:|
| 1 | `matlab` | 1717 | 1710 |
| 2 | `shared` | 1057 | 1000 |
| 3 | `stats` | 771 | 610 |
| 4 | `eml` | 758 | 758 |
| 5 | `nnet` | 714 | 714 |
| 6 | `robust` | 651 | 649 |
| 7 | `images` | 632 | 512 |
| 8 | `signal` | 506 | 470 |
| 9 | `dsp` | 419 | 392 |
| 10 | `fininst` | 419 | 419 |
| 11 | `map` | 416 | 416 |
| 12 | `hdlcoder` | 406 | 404 |
| 13 | `wavelet` | 388 | 354 |
| 14 | `ident` | 388 | 388 |
| 15 | `vision` | 387 | 384 |
| 16 | `comm` | 386 | 370 |
| 17 | `finance` | 358 | 358 |
| 18 | `audio` | 336 | 201 |
| 19 | `bioinfo` | 324 | 324 |
| 20 | `mbc` | 309 | 309 |
| 21 | `lte` | 278 | 277 |
| 22 | `simulink` | 217 | 214 |
| 23 | `mpc` | 208 | 208 |
| 24 | `msblks` | 195 | 195 |
| 25 | `control` | 183 | 183 |
| 26 | `5g` | 176 | 169 |
| 27 | `pde` | 176 | 176 |
| 28 | `c2b` | 161 | 156 |
| 29 | `coder` | 154 | 153 |
| 30 | `aero` | 148 | 148 |
| 31 | `physmod` | 146 | 136 |
| 32 | `nav` | 140 | 119 |
| 33 | `wlan` | 138 | 138 |
| 34 | `fixedpoint` | 135 | 134 |
| 35 | `antenna` | 134 | 134 |
| 36 | `phased` | 131 | 131 |
| 37 | `radar` | 125 | 125 |
| 38 | `fusion` | 114 | 114 |
| 39 | `globaloptim` | 112 | 112 |
| 40 | `rf` | 105 | 105 |
| 41 | `rl` | 103 | 103 |
| 42 | `fuzzy` | 98 | 95 |
| 43 | `idelink` | 92 | 92 |
| 44 | `driving` | 89 | 89 |
| 45 | `ros` | 88 | 83 |
| 46 | `lidar` | 88 | 88 |
| 47 | `curvefit` | 84 | 84 |
| 48 | `whdl` | 83 | 83 |
| 49 | `symbolic` | 81 | 81 |
| 50 | `sldv` | 79 | 79 |
| 51 | `rfpcb` | 76 | 76 |
| 52 | `slcontrol` | 75 | 70 |
| 53 | `plccoder` | 74 | 58 |
| 54 | `simbio` | 71 | 71 |
| 55 | `target` | 69 | 65 |
| 56 | `rtw` | 69 | 69 |
| 57 | `datafeed` | 65 | 65 |
| 58 | `autoblks` | 65 | 65 |
| 59 | `parallel` | 63 | 63 |
| 60 | `textanalytics` | 63 | 63 |
| 61 | `instrument` | 62 | 62 |
| 62 | `predmaint` | 60 | 60 |
| 63 | `robotics` | 60 | 60 |
| 64 | `satcom` | 55 | 55 |
| 65 | `edalink` | 53 | 49 |
| 66 | `bluetooth` | 52 | 52 |
| 67 | `econ` | 52 | 52 |
| 68 | `uav` | 45 | 44 |
| 69 | `sldo` | 42 | 42 |
| 70 | `soc` | 40 | 33 |
| 71 | `optim` | 36 | 36 |
| 72 | `aeroblks` | 35 | 35 |
| 73 | `serdes` | 35 | 35 |
| 74 | `compiler` | 33 | 32 |
| 75 | `rfblks` | 31 | 31 |
| 76 | `visionhdl` | 30 | 30 |
| 77 | `database` | 30 | 30 |
| 78 | `slrealtime` | 29 | 28 |
| 79 | `stateflow` | 28 | 28 |
| 80 | `icomm` | 26 | 26 |
| 81 | `mcb` | 26 | 26 |
| 82 | `rptgen` | 26 | 26 |
| 83 | `imaq` | 25 | 25 |
| 84 | `vnt` | 25 | 25 |
| 85 | `daq` | 24 | 24 |
| 86 | `slcoverage` | 21 | 21 |
| 87 | `risk` | 21 | 21 |
| 88 | `medical` | 21 | 21 |
| 89 | `sldrt` | 18 | 18 |
| 90 | `vdynblks` | 16 | 16 |
| 91 | `simrf` | 16 | 16 |
| 92 | `slrequirements` | 15 | 15 |
| 93 | `si` | 14 | 14 |
| 94 | `compiler_sdk` | 14 | 14 |
| 95 | `local` | 11 | 10 |
| 96 | `rptgenext` | 11 | 8 |
| 97 | `geoweb` | 10 | 10 |
| 98 | `wt` | 9 | 9 |
| 99 | `slde` | 9 | 9 |
| 100 | `hdlverifier` | 7 | 7 |
| 101 | `dsphdl` | 7 | 7 |
| 102 | `gpucoder` | 6 | 6 |
| 103 | `sysarch` | 5 | 5 |
| 104 | `slreportgen` | 4 | 4 |
| 105 | `simulinktest` | 4 | 4 |
| 106 | `exlink` | 3 | 3 |
| 107 | `fixpoint` | 3 | 3 |
| 108 | `dnnfpga` | 2 | 2 |
| 109 | `deployment` | 2 | 2 |
| 110 | `vntapps` | 2 | 2 |
| 111 | `dotnetbuilder` | 2 | 2 |
| 112 | `slsim` | 2 | 2 |
| 113 | `systemcomposer` | 2 | 2 |
| 114 | `experiments` | 1 | 1 |
| 115 | `sl3d` | 1 | 1 |
| 116 | `slcheck` | 1 | 1 |
| 117 | `classdiagram` | 1 | 1 |
| 118 | `ddom` | 1 | 1 |
| 119 | `dds` | 1 | 1 |
| 120 | `comparisons` | 1 | 1 |
| 121 | `safety` | 1 | 1 |

**子表读法**：本列数字**不能相加得总数**——跨组重名合计 559（14 个最大组合计 8,826 + 其余 107 组合计 7,792 = 16,618，而全量唯一名为 16,059，差 559）。同名函数在多个工具箱各有一份副本（如 `slblocks`、`rtwmakecfg`），去重后只算一次。


---

## 5. 硬件驱动类的识别规则与分组

**识别规则**：按 MathWorks **产品归属**判定，不看函数名关键词。判据是「该目录是否是为特定硬件/仪器/实时目标提供驱动与 I/O 通信的产品」，而不是「是否与硬件沾边」。

### 5.1 严格排除的 7 组（240 唯一名 / 253 文件）

| 组目录 | 对应产品 | `.m` 文件 | 唯一名 |
|---|---|---:|---:|
| `target` | Simulink Target Support（板级支持） | 69 | 65 |
| `instrument` | Instrument Control Toolbox | 62 | 62 |
| `slrealtime` | Simulink Real-Time | 29 | 28 |
| `icomm` | Instrument Control 的 interprocess I/O 组件 | 26 | 26 |
| `imaq` | Image Acquisition Toolbox | 25 | 25 |
| `daq` | Data Acquisition Toolbox | 24 | 24 |
| `sldrt` | Simulink Desktop Real-Time | 18 | 18 |
| **合计** | — | **253** | **240** |

### 5.2 保留、但排在最后批次的边界 9 组（1,094 唯一名 / 1,121 文件）

**Leader 裁决：不排除**。理由：这 9 组是代码生成 / 无线 / 机器人工具链，不是硬件驱动，性质与 5.1 不同；但**排序放到最后批次，不进主进度分母之外的优先队列**。

| 组目录 | 对应产品 | `.m` 文件 | 唯一名 |
|---|---|---:|---:|
| `hdlcoder` | HDL Coder | 406 | 404 |
| `lte` | LTE Toolbox | 278 | 277 |
| `wlan` | WLAN Toolbox | 138 | 138 |
| `ros` | ROS Toolbox | 88 | 83 |
| `whdl` | DSP HDL / 定点 HDL 工具链 | 83 | 83 |
| `bluetooth` | Bluetooth Toolbox | 52 | 52 |
| `soc` | SoC Blockset | 40 | 33 |
| `visionhdl` | Vision HDL Toolbox | 30 | 30 |
| `gpucoder` | GPU Coder | 6 | 6 |
| **合计** | — | **1,121** | **1,094** |

若这 9 组也一并排除，分母会降到 **14,734**——**本轮不采用**。

### 5.3 严格硬件 7 组中「跨组重名仍留分母」的 4 个函数（对账必须知道）

这 4 个名字同时存在于硬件组与非硬件组，去重后仍保留在分母里（因此 240 只减掉 236）：

| 函数名 | 出现在硬件组 | 同时出现的非硬件组（节选） |
|---|---|---|
| `getblockhelpmapnameandpath` | `instrument`, `slrealtime` | `aeroblks`, `audio`, `c2b`, `coder`, `comm`, `driving`, `dsp`, `fixedpoint`, `fusion`, `lidar`, `nav`, `phased`, `radar`, `ros`, `rtw`, `satcom`, `serdes`, `shared`, `simulink`, `slde`, `sysarch`, `uav`, `vision`, `visionhdl`, `whdl` |
| `rtwmakecfg` | `imaq`, `slrealtime`, `target` | `aeroblks`, `comm`, `dsp`, `edalink`, `fuzzy`, `ident`, `mbc`, `rtw`, `shared`, `simulink`, `vision` |
| `rtwtargetinfo` | `target` | `c2b`, `coder`, `dsp`, `gpucoder`, `plccoder`, `ros`, `serdes`, `sldv`, `soc` |
| `slblocks` | `daq`, `icomm`, `imaq`, `instrument`, `sldrt`, `slrealtime` | 50 个组，含 `aeroblks`, `audio`, `autoblks`, `c2b`, `coder`, `comm`, `control`, `dds`, `driving`, `dsp`, `dsphdl`, `edalink`, `fixedpoint`, `fusion`, `fuzzy`, `hdlcoder`, `ident`, `lidar`, `mcb`, `mpc`, `msblks`, `nav`, `nnet`, `phased`, `physmod`, `radar`, `rl`, `robotics`, `robust`, `ros`, `rptgenext`, `rtw`, `safety`, `satcom`, `serdes`, `si`, `simrf`, `simulink`, `simulinktest`, `sl3d`, `slcontrol`, `slde`, `sldo`, `sldv`, `slrequirements`, `soc`, `stateflow`, `stats`, `uav`, `vdynblks`, `vision`, `visionhdl`, `vnt`, `whdl` |

这 4 个都是 Simulink 工具箱的注册样板函数（`slblocks.m` / `rtwmakecfg.m` / `rtwtargetinfo.m` / `getblockhelpmapnameandpath.m`），每个工具箱都会复制一份，属结构性重复，不代表重复实现。

---

## 6. 跨组重名 559 的说明（组和不可当总数）

- 14 个最大组的唯一名合计：**8,826**
- 其余 107 组唯一名合计：**7,792**
- 两者相加：**16,618**
- 全量唯一名：**16,059**
- 差额 **559** = 跨组重名（同一函数名在 ≥2 个工具箱各有 `.m` 文件），去重时只保留 1 个。

因此**任何"按组合计"的读数都会比真实分母大 559**，对账时必须以去重后的 16,059（或除硬件后的 15,823）为准。

---

## 7. 范围裁决记录（Leader，2026-12-06）

| # | 裁决 | 采纳结果 |
|---:|---|---|
| 1 | 边界 9 组**不排除**（代码生成/无线/机器人与硬件驱动性质不同），但排最后批次 | 分母不减 1,094 |
| 2 | 分母取 **15,823**（严格 7 组排除后），不用 14,734 | 采用 15,823 |
| 3 | `matlab/hardware` 的 26 个唯一名**不扣**（Support Package 框架而非驱动；扣了会使 Base 变 2,188 与 §四 2,214 冲突） | Base 保持 2,214 不动 |
| 4 | 所有数字必须带「`.m` 口径下限」声明 | 见 §1 与本文各处 |

> 关于 §1.1 的定性（Leader 已采纳）：`docs/parity-base-matlab.md` §1.1（L14–15）只收 `matlabroot/toolbox/matlab/**`，Optimization 等工具箱专属函数被**范围声明**排除，**不是分母漏项 bug**。因此 2,214 只能算 **Base MATLAB 的完成度**，不能当「完全对齐 R2026a」的基准；真正的全量基准由本文件给出。

---

## 8. 局限与未决

1. **builtin 缺口（最大不确定项）**：各工具箱的 builtin 不在磁盘，本统计无法枚举。Base 侧缺口已量化（约 504 个）；各工具箱侧缺口**未量化**，需要按 §1.3 的同款 TOC 探针按产品逐包跑（每包一次 `matlab -batch` 冷启动约 4 分钟，合计成本高），本轮未做。**在补齐之前，15,823 只能当作下限使用。**
2. **`+package` 未纳入**：80,115 个 `.m` 文件（占 70%）被排除。若「完全对齐」最终要覆盖用户可直接调用的包命名空间函数（如 `matlab.lang.*`），分母会显著上升，需要单独裁决口径。
3. **文件口径 ≠ 用户可见 API 口径**：本统计含大量内部工具函数（`*_mex` 包装、`slblocks` 之类样板、`help`/`Contents` 辅助），不等于"用户会调用的函数数"。若要转成 API 口径，还需增加「是否出现在产品 TOC/ref 页」的过滤。
4. 本机 **未安装 `SupportPackages`** 目录，故 Arduino / Raspberry Pi / webcam 等支持包函数计 **0**；这些属于随支持包分发的硬件驱动代码，安装后会进入 5.1 类。

---

## 9. 复现

脚本与原始日志（纯 PowerShell / .NET 目录枚举，未起 cargo、未调用 MATLAB）：

| 文件 | 作用 |
|---|---|
| `target/tmp-9fail/scan_toolbox.ps1` | 初版扫描：全量枚举 + 排除项计数 + matlab 组自校验 |
| `target/tmp-9fail/scan3.ps1` | 主统计：全量唯一名、组表、硬件 7 组 / 边界 9 组 |
| `target/tmp-9fail/scan4.ps1` | 交叉验证：跨组重名、除硬件后分母、top 组与其余聚合 |
| `target/tmp-9fail/scan5.ps1` | 定位严格硬件组中跨组重名的 4 个函数 |
| `target/tmp-9fail/scan.log` / `scan3.log` / `scan4.log` / `scan5.log` | 对应原始输出 |

运行方式：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File target\tmp-9fail\scan3.ps1
```

结果稳定性：同一台机器重复执行，各项计数完全一致（纯文件枚举，无随机性、无时间窗口依赖）。
