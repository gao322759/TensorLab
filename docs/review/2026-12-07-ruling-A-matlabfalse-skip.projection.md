# 用户裁决 A 的静态推演：matlab:false 报错用例会从 FAIL 转成 SKIP

> **本表是静态推演，不是实测**：输入是「用例 json 声明」+「基线报告的逐例判定」，脚本不执行 runner / tensorlab / MATLAB。
> 真实验证须在构建窗口外、由 Leader 发令后跑（见 `docs/review/2026-12-07-ruling-A-matlabfalse-skip.md` §4）。
> 生成器：`tools/analysis/rulingA_projection.cjs`。

## 1. 输入

| 输入 | 大小 | 行数(口径B) | sha256 |
|---|---:|---:|---|
| `docs/testing/toolbox-report.prev.md` | 18097 | 175 | `8CD1A6EC270033C8D6931E6FACF8C83E72C8622D564485C266FC6F0C3DB29AD2` |
| `tests/toolbox_cases/*.json` | 32 个文件 / 458 函数 / 3223 用例 | — | （逐文件 sha 见基线报告 §附录） |

## 2. 用例集口径

| 项 | 数值 |
|---|---:|
| 函数总数 | 458 |
| 用例总数 | 3223 |
| 该报告里**逐例判定**的用例行数 | 70（报告可能只覆盖部分用例） |
| `matlab:false` 函数 | 12 |
| `matlab:false` 用例 | 88 |
| 基线报告里 `FAIL` 用例 | 9 |
| 其中 `matlab:false` 且非超时/非崩溃 ⇒ **本改动后转 SKIP** | **9** |
| 其中 `matlab:false` 但基线记为超时（现 runner 应落 TIMEOUT，不属本改动） | 0 |
| 其中 `matlab:false` 但基线记为崩溃（现 runner 应落 CRASH，不属本改动） | 0 |

基线报告整体分桶（原样抄自逐例判定列，未做任何合并）：

| 桶 | 用例数 |
|---|---:|
| FAIL | 9 |
| KNOWN | 36 |
| PASS | 18 |
| SKIP | 5 |
| WARN | 2 |

## 3. FAIL → SKIP 逐条清单（9 条）

| # | 用例 id | kind | 函数 | json | 基线 detail（改动后原样进 SKIP 的 detail，不会消失） |
|---:|---|---|---|---|---|
| 1 | `ga-boundary-4` | boundary | `ga` | `optimization.json` | TensorLab 报错：Not enough input arguments. \| |
| 2 | `ga-boundary-5` | boundary | `ga` | `optimization.json` | TensorLab 报错：Not enough input arguments. \| |
| 3 | `ga-normal-1` | normal | `ga` | `optimization.json` | TensorLab 报错：Not enough input arguments. \| |
| 4 | `ga-normal-2` | normal | `ga` | `optimization.json` | TensorLab 报错：Not enough input arguments. \| |
| 5 | `ga-normal-3` | normal | `ga` | `optimization.json` | TensorLab 报错：Not enough input arguments. \| |
| 6 | `simulannealbnd-boundary-5` | boundary | `simulannealbnd` | `optimization.json` | TensorLab 报错：Not enough input arguments. \| |
| 7 | `simulannealbnd-normal-1` | normal | `simulannealbnd` | `optimization.json` | TensorLab 报错：Not enough input arguments. \| |
| 8 | `simulannealbnd-normal-2` | normal | `simulannealbnd` | `optimization.json` | TensorLab 报错：Not enough input arguments. \| |
| 9 | `simulannealbnd-normal-3` | normal | `simulannealbnd` | `optimization.json` | TensorLab 报错：Not enough input arguments. \| |

## 4. 桶核算式（改后必须仍相等）

八桶 `PASS + FAIL + WARN + KNOWN + KNOWN-CASE + SKIP + TIMEOUT + CRASH` 对**分母**求和必须等于分母：
全量分母 = 3223；`matlab:true` 子段分母 = 3051；`matlab:false` 子段分母 = 88（本改动只在这段内部搬动 FAIL → SKIP，**不新增、不丢失任何用例**）。

改后预期（静态推演值，实测以发令后的日志为准）：

- `matlab:false` 段的 `FAIL` 由基线数降到 **0**（本表 9 条全部转 SKIP，其余本来就不是 FAIL）；
- 该段 `SKIP` 增加 **9** 条；
- 该段 **仍然不能写「通过」**：`SKIP ＝ 未校验`，通过条件仍是 `PASS ≥ 1 且 SKIP = 0 且 INC = 0`。