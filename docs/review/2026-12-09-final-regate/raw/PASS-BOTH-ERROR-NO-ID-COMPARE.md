# `PASSED_BOTH_ERROR_NO_ID_COMPARE` 逐段计数（abnormal 用例、TL 报错、MATLAB 也报错 ⇒ 判 PASS，两侧 message/identifier 从未比对）

生成时间：2026-12-09 21:18:47；数据源＝各段归档报告表格行，判据：`kind=abnormal` ∧ `verdict=PASS` ∧ `mlOut` 以 `error` 开头。

## 判据出处（源码原文）

`tests\toolbox_compare.mjs:718-728`：

```js
} else if (c.kind === "abnormal") {
    if (tl.ok) { verdict = "WARN"; detail = "TensorLab 接受了越界输入（未报错）"; }
    else { detail = `TensorLab 按预期报错：${tl.error}`;
           if (!noMatlab && c.matlab && ml && ml.ok) { verdict = "WARN"; detail += "；MATLAB 接受了该输入"; } }
```

`else` 分支**不看 `ml` 是否报错、报什么**：TL 一报错即默认 `PASS`，detail 只记 TL 自己的话。**MATLAB 的 message / identifier 不进入比对。**

## 逐段计数

| 段 | 条数 |
|---|---|
| 01 | 15 |
| 02 | 2 |
| 03 | 26 |
| 04 | 46 |
| 05 | 22 |
| 06 | 54 |
| 07 | 34 |
| 08 | 69 |
| 09 | 6 |
| 10 | 12 |
| 11 | 22 |
| 12 | 16 |
| 13 | 2 |
| 14 | 2 |
| 15 | 26 |
| 16 | 10 |
| 17 | 14 |
| 18 | 67 |
| 19 | 8 |
| 20 | 4 |
| 21 | 22 |
| 22 | 4 |
| 23 | 20 |
| 24 | 6 |
| 25 | 18 |
| 26 | 42 |
| 27 | 9 |
| 28 | 72 |
| 29 | 52 |
| 30 | 7 |
| 31 | 28 |
| 32 | 19 |
| **合计** | **756** |

占 `passed=2930` 的 **25.8%**。

## 样本（spfun 两格，Leader 指定）

- `spfun-abnormal-6`：TL `error: real: invalid input: unsupported input type double; expected numeric, logical, or char input` ／ MATLAB `error: MATLAB:feval:argMustBeStringOrHandle 要计算的函数必须表示为字符串标量、字符向量或 function_handle 对象。` ⇒ **PASS**，identifier 不同、未比对
- `spfun-abnormal-7`：TL `error: Not enough input arguments.` ／ MATLAB `error: MATLAB:minrhs 输入参数的数目不足。` ⇒ **PASS**，identifier 不同、未比对

## 报告纪律

- **此列出现 ≠ 该例通过。** 它标注的是「双方都失败了」，不是「行为一致」。
- 只标注，**不改任何 verdict、不进八桶和、不重跑 compare**（Leader 2026-12-09 21:15 四条限定）。
- TL 的 abnormal 报错**多数不带 identifier**（报告原文形如 `error: Matrix must be square.`，MATLAB 为 `MATLAB:square …`），故 identifier 这一维在本轮 756 条上**从未被检验**。
