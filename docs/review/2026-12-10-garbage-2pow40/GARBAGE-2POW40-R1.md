# `2^40 + k` 族定性（只读）—— H1 / H2 双双不成立，实为「注册句柄编号」

> 范围严格按 Leader 22:51 批示：**只查 A4 `boxplot`、A7 `histogram2` 两条路径**，只交事实、不下修复结论、不顺手修 bug。
> 采集时刻 2026-12-10 22:53–22:56（+08:00）。全程序只读：未领单、未占构建窗口、未改任何 `.rs`。
> 被测物：`docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe`（**固化副本**，未用 `target\debug`）。

## 1 结论（按任务要的三选一词汇）

| 假设 | 判定 | 一句话依据 |
|---|---|---|
| **H1：输出槽根本没被写（返回缓冲区既有内容）** | **不成立** | 两条路径都有明确的「分配并写入」代码点：`boxplot.rs:475-476` → `handles_value()`；`histogram2.rs:634` → `register_histogram2_handle(...)`，返回值就是该函数的返回值。 |
| **H2：读未初始化内存** | **不成立** | `k` 不是内存残留：它等于**本进程内此前注册的 plot child 数量**，每多注册一个就 +1、连号、跨调用单调（§3 四组实验）。内存残留不会这样精确对齐。 |
| **替代解释 H3：`2^40 + n` 是绘图子对象（plot child）句柄编号** | **成立（行号级 + 实验双重坐实）** | 计数器基址 `state.rs:1116 next_plot_child_handle: 1u64 << 40`；每次注册 `let id = reg.next_plot_child_handle; reg.next_plot_child_handle += 1;`（`state.rs:3728-3729`、`:3765-3766` 等 14 处同一模式），句柄以 `f64` 返回。 |

**若必须严格二选一**：答案是「**H1 与 H2 均不成立**」，不是「不可判」——两条路径的写入点、以及 k 与注册次序的精确对齐，都已有行号级证据与可复算实验。

## 2 行号级事实：输出写在哪

**A4 `boxplot`**

| 事实 | 位置 |
|---|---|
| 输出契约写明「行向量，元素是创建出来的图形句柄」 | `runmat-runtime\src\builtins\stats\summary\boxplot.rs:31` `description: "Row vector of graphics handles for created box plot primitives."` |
| 渲染后拿句柄、再包成返回值 | `boxplot.rs:475` `let handles = render_boxplot(&boxes, &options)?;`、`:476` `let value = handles_value(handles)?;` |
| 句柄逐个注册（Line / Scatter 两类） | `boxplot.rs:987-995` `register_line_handle(...)` / `register_scatter_handle(...)` |
| 句柄向量 → `Value` | `boxplot.rs:1162-1164` `fn handles_value(handles: Vec<f64>) { let len = ...; Tensor::new(handles, vec![1, len]) }` |
| 已有单测断言句柄数 = 6 | `boxplot.rs:2087` `assert_eq!(handles.len(), 6);` |

**A7 `histogram2`**

| 事实 | 位置 |
|---|---|
| 输出契约写明「返回创建出来的 histogram2 图句柄」 | `runmat-runtime\src\builtins\plotting\ops\histogram2.rs:76` `description: "Handle to the created histogram2 chart."` |
| 渲染后注册句柄，函数返回它 | `histogram2.rs:634-649` `let handle = crate::builtins::plotting::state::register_histogram2_handle(...)` |
| 注册函数体内的分配 | `state.rs:3748` `pub fn register_histogram2_handle(...)`，体内 `:3765-3766` `let id = reg.next_plot_child_handle; reg.next_plot_child_handle += 1;` |

**计数器基址**：`state.rs:1116` `next_plot_child_handle: 1u64 << 40` ⇒ `2^40 = 1,099,511,627,776`，正好是我们观测到的 A4 首元素、A7 单元素。

## 3 关键实验：改变前置状态，看 `k` 变不变

四条独立进程（每跑一次都是新进程，状态从零起），全部 `--compat-mode runmat`：

| 实验 | 脚本 | 前置动作 | 结果 | k |
|---|---|---|---|---:|
| E1 | `garb_exp1_a7_alone.m` | 无 | `A7_first` = `1099511627776` | **0** |
| E2 | `garb_exp2_plot_then_a7.m` | 先 `plot(1:3,1:3)`（1 条线） | `A7_after_plot` = `1099511627777`，`A7_again` = `1099511627778` | **1、2** |
| E3 | `garb_exp3_a4_twice.m` | 无 | `A4_first` = `2^40+0..+5`，`A4_second` = `2^40+6..+11` | **0..5、6..11** |
| E4 | `garb_exp4_input_size.m` | 无 | `boxplot(1:3)`（数值）= `+0..+5`；`boxplot('abcdef')`（6 字符）= `+6..+11` | 各 6 个，**与输入长度无关** |

**读数**：`k` 严格等于「此前注册的 plot child 数」，每次注册 +1、连号、进程内单调。这既排除随机脏值，也排除「内存复用残留」（残留不会精确等于注册计数）。

**与 R1 已有观测的闭合**：`chk_open_form5.m` 里 A4 先跑、A7 后跑，A7 得 `2^40+6` —— 正是 A4 注册了 6 个句柄之后的下一个编号。

## 4 这对「误成功」分类意味着什么（只记事实，不改归属）

- A4 / A7 返回的**不是垃圾**，是**合法的绘图子对象句柄**（`handle` id）。所以先前把它们与 A2「算对了但没拦」并列时用的「垃圾族」这个叫法**不准确**：它们是第三类——**该报错却真的把图渲染出来了并返回句柄**。
- 同时成立的事实：R2026a 对这两格**报错**（`stats:boxplot:XNumeric` / `MATLAB:unrecognizedStringChoice`），所以「没拦住 char」这个缺陷本身仍在；只是它的**表现形式**是「真画了图 + 返回真句柄」，不是「吐出垃圾值」。
- 若后续要为这两格加拦截，判据应是「char 输入是否应当进入渲染管线」，**不再是**「返回值是不是垃圾」——这两件事被本报告分开了。

## 5 层归属（供 `TL-GARBAGE-2POW40-FAMILY` 指派参考）

两条路径都在 **vendored 运行时的 builtins** 里，不在 L7 的 `toolbox\**.m`：

- `third_party\runmat\runmat-runtime\src\builtins\stats\summary\boxplot.rs`
- `third_party\runmat\runmat-runtime\src\builtins\plotting\ops\histogram2.rs`
- 句柄注册表：`third_party\runmat\runmat-runtime\src\builtins\plotting\core\state.rs`

⇒ 属 **L5 语言与运行时**（若判定涉及 FigureScene 渲染语义，再拉 viz-lead）。本文只给路径，**不做指派结论**。

## 6 边界（明确未验证）

- 未验证这些句柄 **id 语义是否与 MATLAB 一致**（MATLAB 的 `boxplot` 也返回句柄，但 R2026a 对 char 输入报错，两侧无可比的句柄值）；本报告只判「是不是垃圾 / 是不是未初始化内存」，**不判对齐**。
- 未跑 A4/A7 之外的任何函数（Leader 明确限定两条路径）。
- 未测多进程并发、未测 GPU 路径、未测 `histogram2` 带 name-value 参数的分支。
- 未做任何代码修改，也未给出修法。

## 7 复现命令

```powershell
$exe = 'docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe'
foreach ($s in 'garb_exp1_a7_alone','garb_exp2_plot_then_a7','garb_exp3_a4_twice','garb_exp4_input_size') {
  & $exe run ".tmp\stage\imag-truth\$s.m" --timeout-ms 240000 --compat-mode runmat
}
```
