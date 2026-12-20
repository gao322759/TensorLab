# 两列表：一格一行（EXPECT 来自 MATLAB 捕获 / ACTUAL 来自 r11 `DC88B52C` 现态）

> 本表是**开工前快照**，不是验收结果：c01–c03/p01 尚未取 MATLAB 真值（按 Leader 待命指令未执行任何 exe），标 `NOT_CAPTURED`。
> 验收时由 `GEN-EXPECT.ps1` + `CHECK-CSTYLE.ps1` 从捕获重新生成机器判定表 `raw\CHECK-<tag>.tsv`；本表只作人读对照。

| 格 | ML exit | ML stdout B | ML ERRID | EXPECT | r11 exit | r11 stdout B | r11 ERRID | 现态 |
|---|---|---|---|---|---|---|---|---|
| b01 | 1 | 0 | 0 | PARSE_REJECT | 1 | 28 | 1 | 运行期错(期望解析期) |
| b02 | 0 | 36 | 0 | LEGAL | 1 | 28 | 1 | 被拒(期望合法) |
| b03 | 1 | 0 | 0 | PARSE_REJECT | 1 | 30 | 1 | 运行期错(期望解析期) |
| b04 | 0 | 26 | 0 | LEGAL | 0 | 17 | 0 | 合法(与期望同形) |
| b05 | 1 | 0 | 0 | PARSE_REJECT | 0 | 15 | 0 | 静默接受(期望拒绝) |
| b06 | 1 | 0 | 0 | PARSE_REJECT | 1 | 28 | 1 | 运行期错(期望解析期) |
| b07 | 1 | 0 | 0 | PARSE_REJECT | 0 | 22 | 0 | 静默接受(期望拒绝) |
| b08 | 1 | 0 | 0 | PARSE_REJECT | 0 | 17 | 0 | 静默接受(期望拒绝) |
| b09 | 0 | 26 | 0 | LEGAL | 0 | 17 | 0 | 合法(与期望同形) |
| b10 | 1 | 0 | 0 | PARSE_REJECT | 0 | 17 | 0 | 静默接受(期望拒绝) |
| b11 | 1 | 0 | 0 | PARSE_REJECT | 0 | 17 | 0 | 静默接受(期望拒绝) |
| b12 | 1 | 0 | 0 | PARSE_REJECT | 0 | 2 | 0 | 静默接受(期望拒绝) |
| b13 | 1 | 0 | 0 | PARSE_REJECT | 0 | 2 | 0 | 静默接受(期望拒绝) |
| c01 | NOT_CAPTURED | - | - | PENDING | NOT_CAPTURED | - | - | 待窗后同批取 |
| c02 | NOT_CAPTURED | - | - | PENDING | NOT_CAPTURED | - | - | 待窗后同批取 |
| c03 | NOT_CAPTURED | - | - | PENDING | NOT_CAPTURED | - | - | 待窗后同批取 |
| p01 | NOT_CAPTURED | - | - | PENDING | NOT_CAPTURED | - | - | 待窗后同批取 |

## 补充（06:0x，Leader 06:05 指令）：两格仪器而非一格

| 格 | 角色 | 改前（r11 实测捕获） | 改后必须 |
|---|---|---|---|
| `p01`（`y = x(false);`） | CONTROL：证明 `try/catch` 还活着 | 打印 `ERRID=`（运行期错误会进 catch） | 仍打印 `ERRID=` ⇒ 否则 `PROBE_BROKEN=1` |
| `p02`（`y = {1}[2];`） | TRANSITION：证明「运行期→解析期」真的发生 | **打印** `ERRID=`（b01/b03/b06 同族实测：`RunMat:SliceNonTensor` / `RunMat:IndexOutOfBounds`，exit 1） | **不打印** `ERRID=` 且 `EXIT != 0` ⇒ 否则 `TRANSITION_FAILED=1` |

反例记录（不采用）：`x = [1 2]; y = x[2]`（= `b12.m`）在 r11 上是 `exit 0` / stdout `2` / 无 `ERRID`，
因为 `[1 2]` 是真向量、`x[2]` 命中真实元素 ⇒ 静默正确. 用它做转变证明 `PRE` 恒为 0，判据恒假.
（证据：`2026-12-11-l3-cell-bracket-postfix\raw\b12_r11.out.bin` 2 B、`EXITS-r11.tsv` b12=0。）

判据落地：`CHECK-CSTYLE.ps1` 新增 `-PreTag`（默认 `r11`），`p02` 的 PRE 侧缺捕获即 `ERROR` + exit 2，不许用常识替代捕获.