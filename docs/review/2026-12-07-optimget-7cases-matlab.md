# `optimget` 全部 7 条用例：MATLAB R2026a 真值（raw Buffer + fatal UTF-8）

> 采集：`spawnSync(MATLAB.exe,["-batch",…],{encoding:"buffer"})` → `TextDecoder("utf-8",{fatal:true})`；
> `utf8_fatal_error=null`、`roundtrip=true`、`U+FFFD=0`、stdout 568 B / stderr 0 B / 15.6 s。
> 用例文本 = 当前 `tests/toolbox_cases/optimization.json` 原文（`setup`+`code`）。

| # | 用例 | 类别 | 用例文本 | 是否报错 | identifier | message 原文 | 返回值 |
|---:|---|---|---|---|---|---|---|
| 1 | `optimget-normal-1` | normal | `opts=struct('MaxIter',100,'TolX',1e-6); v=optimget(opts,'MaxIter');` | 否 | — | — | `v=100` |
| 2 | `optimget-normal-2` | normal | `opts=struct('MaxIter',100,'TolX',1e-6); v=optimget(opts,'TolX');` | 否 | — | — | `v=9.9999999999999995e-07` |
| 3 | `optimget-normal-3` | normal | `opts=struct('MaxIter',100,'TolX',1e-6); v=optimget(opts,'MaxIter',42);` | 否 | — | — | `v=100` |
| 4 | `optimget-boundary-4` | boundary | `opts=struct('MaxIter',100,'TolX',1e-6); v=optimget(opts,'TolX',0);` | 否 | — | — | `v=9.9999999999999995e-07` |
| 5 | `optimget-boundary-5` | boundary | `opts=struct('MaxIter',100,'TolX',1e-6); v=optimget(opts,'TolX',[]);` | 否 | — | — | `v=9.9999999999999995e-07` |
| 6 | `optimget-abnormal-6` | abnormal | `opts=struct('MaxIter',100,'TolX',1e-6); v=optimget(opts,'Missing');` | **是** | `MATLAB:optimget:InvalidPropName` | 选项名称 'Missing' 无法识别。有关可能值，请参阅 OPTIMSET。 | — |
| 7 | `optimget-abnormal-7` | abnormal | `opts=struct('MaxIter',100,'TolX',1e-6); v=optimget([],'MaxIter',7);` | 否 | — | — | `v=7` |

**小计：7 条用例，MATLAB 报错 1 条、正常返回 6 条。**

## 结论

- **只有 `optimget-abnormal-6` 报错**（`MATLAB:optimget:InvalidPropName`，选项名 `'Missing'` 不存在）——这条是 abnormal 用例的**正确期望**；
- **`optimget-abnormal-7`（`optimget([],'MaxIter',7)`）MATLAB 不报错，返回默认值 `7`** ⇒ 属于「双方都不报错」，若历史上被记作 `ML_ERR_ONLY`/「TL 校验缺失」就是**假 PASS/零覆盖**，不是实现缺陷；
- `normal-3` / `boundary-4` / `boundary-5` 用的是**真实选项名**（`'MaxIter'` / `'TolX'`），MATLAB 正常返回 ⇒ 这 3 条在 01:23 版是 `ML_ERR_ONLY`（旧版传 `'Missing'`），**当前版已不再是**（对应 74 条里「输入过时失效」的 3 条）；
- 因此「optimget 3 条失效」与当前文件**不冲突**：失效的正是 normal-3/boundary-4/boundary-5 这 3 条；abnormal-6 仍报错（仍属 6a/实现侧讨论范围）、abnormal-7 本就不该报错。