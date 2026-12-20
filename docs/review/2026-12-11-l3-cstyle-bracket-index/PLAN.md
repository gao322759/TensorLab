# 开工前准备（仅落盘，未编译、未跑任何 exe、未动 `target\`）

任务卡：`TL-L3-CSTYLE-BRACKET-INDEX`（r1，2026-12-11 06:00）
状态：**待窗号**。本文件只固定判据与期望值，等窗关后按卡执行。

---

## 1. 判据（唯一一条，来自卡 r1）

```
if in_cell_expr && !tokens_adjacent(pos-1, pos)  =>  '[' 开始新元素（不报错）
else                                            =>  解析期错误，报错文本须含指向 '[' 的列号
```
落点：`runmat-parser\src\parser\expr.rs:225`（`parse_postfix_with_base` 的 `LBracket` 分支），参照同函数 `:238-242` 的 `LBrace` 分支形态，不新造语义。
**禁止**在解释器/执行器加运行时前置校验来「看起来拒绝」——那正是本单要消灭的形态。

## 2. 期望分布（卡 r1 已确认，替代原稿）

| 判定 | 格 | 数量 |
|---|---|---|
| `AGREE_OK`（合法、与 MATLAB 同值） | b02 / b04 / b09（+ 本轮新增 c01 / c03 若与 b02 同形） | 3 |
| 解析期拒绝（stdout 0 B 或明确 parse error，**不是** `RunMat:*`） | b01 / b03 / b05 / b06 / b07 / b08 / b10 / b11 / b12 / b13（+ c02） | 10 |

> 原稿「7 转解析 + 3 转解析 + 2 不变」= 10 拒 / 2 合，**作废**；差额正是 b02（`{1 [2]}` 在 R2026a 合法：36 B / `5e990e0ffef65151015283259a76f994ce108bd3dc2a7c299fce663008d3da69`）。

## 3. 「转成解析期」怎么证（卡 3）

不能只报 id 变化。探针统一为：

```matlab
try
  <被测语句>
  <取值/打印>
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
```

- **MATLAB 侧**：解析期错误在 `try` 之外抛出 ⇒ 不打印 `ERRID`、脚本终止。现有 10 格已现采满足（stdout 0 B）。
- **改后 TL 侧**：必须**同样不打印 `ERRID=` 且脚本终止**。若打印了 `ERRID=`，说明仍是运行期异常 ⇒ **判不通过**，即使 id 变了。

## 4. 三格专项（卡 2）

| 格 | 源码 | 期望 |
|---|---|---|
| c01（本轮新写，未跑） | `c = {[1] [2]};` | 合法 1×2 cell |
| c03（本轮新写，未跑；**与 b02 逐字节同** `8733046222eef10d12ed02a7931546eda1148b628a6daafb59e78b9c99e0d238`） | `c = {1 [2]};` | 合法 1×2 cell |
| c02（本轮新写，未跑） | `c = {[1][2]};` | 解析期拒绝 |

三格的 MATLAB 真值**尚未取**（本轮按 Leader 指令待命，未执行任何 exe）；窗关后与 TL 复跑同批取。

## 5. 回归门（不是修 K85）

载体 = 改完后**新构建的同一 exe**；三方对照 `E223E4F4`（r10 锚）/ `DC88B52C`（r11 锚）/ 新 exe。

| 集 | 期望 |
|---|---|
| 本单 13 格（+ c01–c03） | 按 §2 分布 |
| K85 的 18 格 IMAG | **逐格零变化** |
| guard 4 格 | **逐格零变化** |

任何变化**逐格上报**，不得写成「顺带修好了」。

## 6. 窗内执行顺序（拿到窗号后）

1. 落 `expr.rs` 快照到 `snapshots\`（改前三元组）；
2. `cargo check -p runmat-parser` 取 `^warning`/`^error` 计数（改前）；
3. 只改 `:225` 一段；
4. `cargo check` 取改后计数，警告增量须 = 0 并贴两条原文；
5. 计划任务通道构建（会话外、GBK bat、`LogonType=Interactive`、`DisallowStartIfOnBatteries=false`、cargo 绝对路径 `C:\Users\admin\.cargo\bin\cargo.exe` 前置 PATH、日志首行打 cargo 绝对路径）；
6. 固化副本 + 三元组（bytes / LF / CR / sha256 / mtime），与 r10、r11 三方对照；
7. 13+c01–c03 → §2；18 IMAG + guard 4 → §5；全部落 `raw\`，判定表由脚本生成。

## 7. 本目录现状

- `cases\c01.m` 131 B / `750eb8e8b6ef543ef5b3ec47587a298cd0c6671a472c84ec066313382f35249f`
- `cases\c02.m` 102 B / `45c188e75817d2f3a3c05a1d43a64bb50e4bdf08d8ead3194f2519ca74eb1601`
- `cases\c03.m` 129 B / `8733046222eef10d12ed02a7931546eda1148b628a6daafb59e78b9c99e0d238`
- **未执行任何 exe、未编译、未写 `target\`、未改源码、未碰 `tests\` 与任何尺子。**
