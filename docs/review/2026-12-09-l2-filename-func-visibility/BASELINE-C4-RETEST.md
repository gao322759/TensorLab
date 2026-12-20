# C4 重验（判据作废后的补齐）— 同一编译合成内的裸名可达性

生成：2026-12-09 22:4x · numeric-core-lead
起因：Leader 22:43「`which`/`exist` 一律不作数」+ 22:43（第二批）「C4 重验，一次跑全 6 名」
跑法：`.tmp\k13\fname-baseline-20261209-2240\retest_c4.ps1`
原件：`.tmp\k13\fname-baseline-20261209-2240\out\C4B_samecomp.*.bin`
状态：**一次跑全 6 名；不构建；未碰 exe**

---

## 0 前置校验（原文）

```
EXE_BYTES=180847104
EXE_SHA=BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE MATCH=True
```

## 1 布局（g5 式，与 C2 同型）

目录 `c4b_samecomp\` 内：
- 6 个**兄弟文件**，每个文件的 stem 与被声明的函数名**不同**，函数体返回值刻意做成可区分：
  | 文件（stem） | 声明的函数名 | 返回 |
  |---|---|---|
  | `zz_sib1.m` | `bilinear_sub` | `x + 101` |
  | `zz_sib2.m` | `sub_poly` | `x + 102` |
  | `zz_sib3.m` | `inv_bilinear` | `x + 103` |
  | `zz_sib4.m` | `fcdf_one` | `x + 104` |
  | `zz_sib5.m` | `run_workload` | `x + 105` |
  | `zz_sib6.m` | `tl_bench_loop` | `x + 106` |
- 1 个脚本 `run_c4b.m`，对 6 个名字做**字面裸名调用**（不用 `feval`、不用 `which`），每次 `x = 7`，逐个 `try/catch` 并打印**返回值或 identifier**。

判读表：`bilinear_sub(7)=108 / sub_poly(7)=109 / inv_bilinear(7)=110 / fcdf_one(7)=111 / run_workload(7)=112 / tl_bench_loop(7)=113`。

## 2 结果（原文，一次跑全 6 名）

```
EXIT=0 MS=336
C4B_START
C4B bilinear_sub CALL 108
C4B sub_poly CALL 109
C4B inv_bilinear CALL 110
C4B fcdf_one CALL 111
C4B run_workload CALL 112
C4B tl_bench_loop CALL 113
C4B_END
```
- stdout 167 B / `302BC6F09DA08FD81F50034285B9BDB5BA8AF47F4D43BAECE6F416A87A04C86D`
- stderr 13 B / `6A1217CB053E3CAEEF413C6D4151CEA4B6D02FDDD80B265C305D5B6D91A76DBB`（`[VM 43.0 ms]`）

**逐名一行（Leader 要求格式）**
| 调用 | 结果 |
|---|---|
| `bilinear_sub(7)` | 返回 **108**（= 兄弟文件 `zz_sib1.m` 里 `bilinear_sub` 的 `7+101`） |
| `sub_poly(7)` | 返回 **109** |
| `inv_bilinear(7)` | 返回 **110** |
| `fcdf_one(7)` | 返回 **111** |
| `run_workload(7)` | 返回 **112** |
| `tl_bench_loop(7)` | 返回 **113** |

6/6 全部命中「stem ≠ 函数名」的兄弟声明，值与判读表**逐格吻合**。

## 3 结论（现在由**调用判据**支撑）

**「作用域从全局缩小到同一编译合成内」——成立。**
- 同一编译合成内（兄弟文件被一并合成）：**可达**（6/6 命中，值与构造吻合）；
- 全局（无关目录裸调，即原 C4 的 `which`/`exist` 观测）：原结论作废，**本报告不作任何全局性断言**——因为全局面这次没有用调用判据测，**不外推**。

⇒ 本单缺陷面应表述为：**同一编译合成内，`stem ≠ 声明名` 的兄弟声明可被裸名命中**；对「全局是否可见」本报告**不表态**（原判据作废、未以调用重测）。

## 4 与前一份基线的关系

- `BASELINE.md:103` 与 `FIX-ORDER.md:415` 的 C4 判据行（`which`/`exist`）**仍标作废**，本报告**不恢复**它们，只补上「合成内可达」这一条由调用判据支撑的事实；
- `BASELINE.md:130` 与 `FIX-ORDER.md:422` 已按 Leader 22:43 的指定措辞改写（见两份文件当前版本），本报告是该改写所要求的「重验」。
