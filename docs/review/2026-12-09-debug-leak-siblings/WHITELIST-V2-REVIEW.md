# 白名单 v2 · 非当事人复核（runtime-lead）

> 复核对象：`docs\review\2026-12-09-debug-leak-siblings\WHITELIST-19.md`（= **24,622 B / LF 237 / CR 0 / `24AAA7A63311A86292A2B27DE4106F3B2843BDA7BD3D12CA428BD41CE4F0B465`**，Leader 21:26 给的 v2）。
> 复核方式：**自己读源码验**，不采信文件里的行号断言。只读，未改任何源码。结论只写「复核一致 / 不一致」，**不裁谁对**。

## A 三个 `[证实不相关]`（`cat` 三点）——**复核一致**

### A.1 我自己验到的链条（全部逐行读过）

| 环节 | 位置 | 原文要点 |
|---|---|---|
| 枚举 | `array\shape\cat.rs:495` `enum CatCategory`；含 `Char` 变体（全文件 `CatCategory::Char` 使用可证） | — |
| 分类输入侧 | `:732-751` `for value in inputs` 的 `infer_category` 循环；`:748-749` `Value::CharArray(_) => { has_char = true; all_logical = false; }` | char **必被看见** |
| 混合前置拒绝 | `:774-776` `if has_char && (has_complex \|\| has_logical) { return Err(cat_err("cat: cannot mix char arrays with other classes")) }`；`:777-780` char+complex/string 同类拒绝 | 混用先报错，不进入分派 |
| 分类出口 | `:783-793`：`has_string` → `String`；`else if has_char` → **`Ok(CatCategory::Char)`（`:785-786`）** | char 单独出现 ⇒ `Char` |
| 分派 | `:660-668` `match category { … CatCategory::Char => cat_char_arrays(dim_zero, inputs)`（`:663`）`… CatCategory::Complex => cat_complex_arrays`（`:666`）`… CatCategory::Numeric => cat_numeric_tensors`（`:667`）`}` | `Char` 臂**先于** `Numeric`/`Complex` 臂 |
| 目标函数定义 | `cat_numeric_tensors` `:830`；`cat_complex_arrays` `:1018`；`cat_char_arrays` `:1210`；`cat_gpu_values` `:1306` | — |
| 调用点穷举 | `cat_numeric_tensors` 唯一调用 = `:667`；`cat_complex_arrays` = `:666` 与 `:1407`（后者在 `category == Complex` 分支内）；`cat_gpu_values` 唯一调用 = `:657` | 无比其它入口 |

⇒ `:841`（在 `cat_numeric_tensors` 内）、`:1040`（在 `cat_complex_arrays` 内）**结构上拿不到 char**，结论成立。

### A.2 `:1424`（`cat_gpu_values` 内）：结论一致，但**机制描述需要一处补正**

- numeric 的写法暗示「char 在分派处被截走、`:1414` 只是额外保险」。
- **实际是**：`:656-658` 只要输入里**有一个** `Value::GpuTensor` 就**先**进 `cat_gpu_values`，**此时尚未分类**（`determine_category` 在 `:660` 才调）。所以 char + gpuArray 的组合是**进了函数才被拦**的：
  - `:1400` `let category = determine_category(&gathered_values, &output_like)?;`（gather 之后再分类）
  - `:1414` `if !matches!(category, CatCategory::Numeric) { return Err(cat_err("cat: gpuArray concatenation requires numeric data")); }`
  - `:1422-1425` 之后才 `tensor::value_into_tensor_for("cat", value)`（`:1424`）
- ⇒ **`:1414` 不是「额外保险」，它是 GPU 路径的唯一拦截点**。结论（char 到不了 `:1424`）不变，但若有人把 `:1414` 当冗余删掉，`:1424` 立刻可达。

## B 两个 `[判据不足 = UNKNOWN]`（`classlin:1549` / `:1561`）——**复核一致：我同样找不到判据**

### B.1 这两格确实是转换点

```rust
// classification_linear.rs:1544-1554
fn numeric_matrix_for_fit(value: Value) -> BuiltinResult<Tensor> {
    let tensor = match value {
        Value::SparseTensor(sparse) => sparse.to_dense()…,
        other => tensor::value_into_tensor_for(FITCLINEAR_NAME, other)…,   // :1549
    }?;
    ensure_integer_tensor_exact(&tensor, "predictors")?;
    Ok(tensor)
}
// :1556-1566  同形，:1561 用 PREDICT_NAME
```
char 会落到 `other` 臂 ⇒ 是真实入口。

### B.2 调用者（我自己扫的四处）

| 调用点 | 语义 |
|---|---|
| `:634` | `fitclinear` 的 `x`（`normalize_observation_matrix` 之前） |
| `:754` | **表格 predictor 列**：`:748` `for name in &predictor_names` 逐列取 `variables.fields.get(name)`，错误文案 `"fitclinear: predictor variable '{name}' must be numeric"` |
| `:1526` | `predict` 的表格原始预测列 |
| `:1534` | `predict` 的 `x` |

### B.3 为什么「确实没有判据」成立

- 决定性因素不是代码，而是**语义规格**：MATLAB 是否允许把 `char`/`categorical` 列作为 `fitclinear` 的 predictor。**这读代码读不出来**。
- 仓库内**没有**该格的 MATLAB 真值（我按 `fitclinear` / `classification_linear` 相关文档面扫过，未见 char 行为真值）。
- ⇒ 判 `[判据不足 = UNKNOWN]`（而非「不相关」）**成立**；两格**同进同退**也成立（同一个 `predictors` 语义，一个 fit 入口一个 predict 入口）。

### B.4 额外发现（**不改上面结论**，建议入库）

`:754` 与 `:1526` 都是 `map_err(|_| …)` —— **与 `fitdist:1351` 完全同一模式：把入口原始错误整体丢弃、换成常量文案**。
⇒ 「改共享入口即全局生效」在 `classlin` 这**两处也不成立**（继 `fitdist` 之后的第 2、3 处）。这几处必须一起点名，否则同样会出假修复。

## C 一句话总账

- `cat` 三点：**复核一致**（`[证实不相关]` 成立）；补正一处机制描述（`:1414` 是 GPU 路径唯一拦截点，非冗余）。
- `classlin` 两格：**复核一致**（`[判据不足 = UNKNOWN]` 成立，我独立也找不到判据）；两格同进同退成立。
- 新增风险点：`classlin:754/:1526` 与 `fitdist:1351` 同属「转发但吞错误的薄壳」，**统一收口方案必须一并处理**。
- **未做**（如实登记）：我没有替这两格下「MATLAB 接受/不接受」的结论，**也没取真值**；`classlin` 之外的 12 个内联点与 6 个包装点**未逐点复核**（本轮只按 Leader 指令核 3 结论 + 2 悬案）。
