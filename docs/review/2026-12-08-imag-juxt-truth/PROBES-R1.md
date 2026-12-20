# TL-L3-IMAG-JUXTAPOSITION-V2 —— 可复跑探针（18 格）+ 两处卡片订正

产物目录：`F:\软件开发\TensorLab\docs\review\2026-12-08-imag-juxt-truth\`
本单**未改任何源码、未开构建窗口、未认领任务**；本文件只交付「取证手段」与「真值/现状对照」。
采集时间：TL 侧 2026-12-11 02:56（冻结 exe `E223E4F4`）；MATLAB 侧 2026-12-11 02:58（R2026a）。

---

## 1. 为什么要有这一份

`tests\` 与 `third_party\runmat\runmat-parser` 内对 `[1 -2i]` / `{1 -2i}` 形态 **0 命中**（02:44 实测）⇒
改 `expr.rs` 既没有现成单测、也没有对拍格，改完只能「人工看一遍」，那不叫验收。
本文件把 12 格归档真值 + 新采 2 格做成**逐格可复跑**的探针，作为改动前后唯一可重复的判据。

## 2. 可复跑方式（命令原文）

TL 侧（任意冻结 exe，输出落 `raw\<case>_<tag>.out.bin|err.bin`）：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "<本目录>\RUN-PROBES.ps1" -Exe "<exe 全路径>" -Tag <tag>
```

> 直接用 `& script.ps1` 会被本机执行策略拒绝（`UnauthorizedAccess`），必须带 `-ExecutionPolicy Bypass`——**这是本机环境事实，不是脚本缺陷**。

MATLAB 侧：因 CJK 路径不能进 `-batch` 参数（坑 89，参数层被 GBK 吞坏且 `-batch` 找不到文件时**不报错退出**），
需先把 `cases\` 与 `RUN_PROBES_MATLAB.m` 复制到 **ASCII 目录**再跑：

```
<MATLAB 全路径>\bin\win64\MATLAB.exe -batch "run('<ASCII 目录>\RUN_PROBES_MATLAB.m')"
```

**跨目录同一性已核**：暂存目录 `F:\tl_tmp\ij\cases\` 与仓内 `cases\` 18 个 `.m` **逐文件 sha256 相同**（`STAGED_SHA_EQUAL=True`，02:58），故 ASCII 暂存不改变被测内容。

## 3. 18 格清单与归档映射

| 文件 | 表达式 | 归档 12 格 | 性质 |
|---|---|---|---|
| `i01.m` | `[1 -2i]` | i1 | **该变** |
| `i02.m` | `[1 - 2i]` | i2 | 该不动 |
| `i03.m` | `[1 -2]` | i3 | 该不动 |
| `i04.m` | `[1 - 2]` | i4 | 该不动 |
| `i05.m` | `[1 -2i 3]` | i5 | **该变** |
| `i06.m` | `2i` | i6 | 该不动 |
| `i07a.m` | `a=1;b=2;[a -b]` | i7/c1 | 该不动 |
| `i07b.m` | `a=1;b=2;[a - b]` | i7/c2 | 该不动 |
| `i07c.m` | `a=1;b=2;[a-b]` | i7/c3 | 该不动 |
| `i07d.m` | `a=1;b=2;a-b` | i7/c4 | 该不动 |
| `i08.m` | `{1 -2i}` | i8 | **该变** |
| `i09.m` | `[1 -2*i]` | i9 | 该不动 |
| `i10a.m` | `[2i]` | i10/a | 该不动 |
| `i10b.m` | `[2 i]` | i10/b | 该不动 |
| `i11.m` | `a=-2;[1 a i]` | i11 | 该不动 |
| `i12.m` | `[1 -2 i]` | i12 | 该不动 |
| `n01.m` | `a=1;[a -2i]` | —（新采） | **该变** |
| `n02.m` | `[1 -2]` | —（新采，与 i03 同形，**故意冗余**以证可复跑） | 该不动 |

每格 `.m` 固定打印四行：`CASE:<名>` / `class` / `size` / 值。四行都留，**不允许只贴通过的那几行**。

## 4. 三列对照（MATLAB 真值 / TL 现状 / 判）

| 格 | R2026a 真值（02:58） | TL 现状 r10（02:56，`E223E4F4`） | 判 |
|---|---|---|---|
| i01 | double **1×2**：`1+0i`、`0-2i` | double **1×1**：`1-2i` | **✗ 该变** |
| i02 | double 1×1 `1-2i` | double 1×1 `1-2i` | ✓ |
| i03 | double **1×2**：`1`、`-2` | double 1×2：`1`、`-2` | ✓ |
| i04 | double 1×1 `-1` | double 1×1 `-1` | ✓ |
| i05 | double **1×3**：`1`、`-2i`、`3` | double **1×2**：`1-2i`、`3` | **✗ 该变** |
| i06 | double 1×1 `2i` | double 1×1 `2i` | ✓ |
| i07a | double 1×2：`1`、`-2` | double 1×2 | ✓ |
| i07b | double 1×1 `-1` | double 1×1 `-1` | ✓ |
| i07c | double 1×1 `-1` | double 1×1 `-1` | ✓ |
| i07d | double 1×1 `-1` | double 1×1 `-1` | ✓ |
| i08 | cell **1×2**：`1`、`-2i` | cell **1×1**：`[1-2i]` | **✗ 该变** |
| i09 | double 1×2：`1`、`-2i` | double 1×2 | ✓ |
| i10a | double 1×1 `2i` | double 1×1 `2i` | ✓ |
| i10b | double 1×2：`2`、`1i` | double 1×2 | ✓ |
| i11 | double 1×3：`1`、`-2`、`1i` | double 1×3 | ✓ |
| i12 | double 1×3：`1`、`-2`、`1i` | double 1×3 | ✓ |
| n01 | double **1×2**：`1`、`-2i` | double **1×1**：`1-2i` | **✗ 该变** |
| n02 | double **1×2**：`1`、`-2` | double 1×2 | ✓ |

**计数（分子/分母都给）**：该变 **4/18**（i01、i05、i08、n01）；该不动 **14/18**，其中 14/14 当前已正确。
⇒ 改动若有任何一格「该不动的动了」，即为回归；若有任何一格「该变的没变」，即未达成。

**口径声明**：TL 每格 `.err.bin` 恒为 13 B（`[VM <n> ms]`），属**测量开销**，不参与判等；判等只用 `.out.bin`。

## 5. 订正 R8（原句保留，只加订正行，不删原句）

### 5.1 卡片 premise 错：「`[1 -2]` 是普通减法 1×1」

> 卡片原句（`TL-L3-IMAG-JUXTAPOSITION-V2` 验收第 2 条）：反向守门：`[1 -2]`（普通减法，1×1）、`[1 - 2i]`（含空格）、`[a -2i]` 等相邻形态必须保持原语义。

**订正（02:58 实测 + 归档旁证）**：`[1 -2]` 的真值是 **1×2（元素 1 与 −2）**，**不是** 1×1 减法；
`[1 - 2]`（减号两侧都有空格）才是 1×1 = `−1`。
归档 `docs\review\2026-12-08-imag-juxt-truth-table.md:19`（i3）同样记 1×2，本文件 `n02.m` 复采再次确认。
**后果**：若按卡片字面去「守门」，会把当前**已经正确**的 i03/n02 **修坏**。守门应以本表为准。

### 5.2 卡片行号与代码形态错：「函数 `rhs_is_imag_literal`（约 L124-142）」

> 卡片原句：相关代码：`third_party\runmat\runmat-parser\src\parser\expr.rs` 的 `rhs_is_imag_literal`（约 L124-142）

**订正（02:44 逐行读码）**：`rhs_is_imag_literal` 是 **`expr.rs:125` 的局部 `let` 绑定，不是函数**；
它所在的 guard 整体是 **`expr.rs:118-143`**，其中决定走向的关键一行是 **`:140-142`（`if !rhs_is_imag_literal { break; }`）**。
卡片给的「函数」形态与「约 L124-142」行号两处均不准。

## 6. 本轮新踩到的三个坑（供坑表归档，我只报不写）

1. **`run()` 不能在脚本内使用**：`RUN-PROBES-MATLAB.m` 首版在 script 里调 `run(f)` ⇒ 报 `错误使用 evalin / 函数或变量 'RUN' 无法识别`（`run` 内部 `evalin('caller', …)` 在脚本作用域失败）。改法：在驱动里 `eval(fileread(f))`。
2. **MATLAB 脚本文件名不能含连字符**：`RUN-PROBES-MATLAB.m` 让 `run` 拼出的 `scriptStem` 是无法 `eval` 的表达式，报错仍是 `函数或变量 'RUN' 无法识别`——**报错指向 RUN，真因在文件名**。改名 `RUN_PROBES_MATLAB.m` 后通过。
3. **`-ExecutionPolicy` 默认拒跑 `.ps1`**：`& script.ps1` 报 `UnauthorizedAccess`；须 `powershell -NoProfile -ExecutionPolicy Bypass -File …`。
   （附带纪律：`.ps1` 内部**不写 CJK 字面路径**，一律用 `$PSScriptRoot` 派生——否则 5.1 按 ANSI 读 UTF-8 无 BOM 脚本会把路径读坏。）

## 7. 资产（现采三元组）

| 件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `RUN-PROBES.ps1` | 1,808 | 44 | 0 | `d71f46867e8674ba743d3dbb8ce7db2e16e4c307818e693d3da8146de754525b` |
| `RUN_PROBES_MATLAB.m` | 417 | 13 | 0 | `b162ecd254ca268943d11dfa88524196a556e795d24d38691322aced019b9fd7` |
| `raw\ALL_matlab.out.bin` | 1,161 | — | — | `870ae080819c5a28a5d942f666779900b36a4d4393fbd0b6c719a86a431c1f5c` |
| `raw\ALL_matlab.err.bin` | 0 | — | — | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`（空文件正是「MATLAB 真跑且无错」的正证据） |

- `cases\` 18 个 `.m` 合计 1,221 B，逐文件 sha 见 `raw\` 同目录清单（复跑后应逐字节相同）。
- `raw\` 共 38 个文件 = 18 格 × (`.out.bin` + `.err.bin`) + `ALL_matlab.out/err.bin`。
- 被测物：`F:\软件开发\TensorLab\docs\review\2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe`（180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`）。

## 8. 结论

`GO-WITH-RISK`（仅就「取证手段」而言）：18 格已逐格可复跑、真值与现状均已落原始字节，改动前后的判据至此成立。
**未动码**——`expr.rs:140-142` 是否改，等 Leader 另批。
