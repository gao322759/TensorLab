
## 8 口径订正与补充（2026-12-11T05:0x，响应 team-leader 05:02:03 一/二/五）

### 8.1 订正：§0 表内「SKIP 108 = 52 + 56」**作废**（原句按 R8 保留，以本节为准）

正确拆分（脚本 `census3.ps1` → `census3.out.txt`，逐函数派生；两栏语义相反，不许合并报）：

| 栏 | 语义 | 例数 | 函数清单（例数） |
|---|---|---|---|
| **E1 有意豁免** | 显式 `matlab:false`，我们**选择**不与 MATLAB 比 | **68** | `allmargin` 5、`kalman` 5（control）；`maxNumCompThreads` 5（elmat）；`imnoise` 9（image）；`btri` 5（numerics）；`ga` 6、`particleswarm` 6、`patternsearch` 6、`simulannealbnd` 6（optimization）；`istft` 5、`pspectrum` 5、`stft` 5（signal） |
| **E2 工具能力不足** | `matlab:true` 但命中 `:398-399` GRAPHICS_RE，被 `:405` 置 false，**比不了** | **40** | `bode` 5、`bodemag` 5、`margin` 5、`nichols` 5、`pzplot` 5（control）；`anova1` 5、`anova2` 5、`kruskalwallis` 5（stats） |
| 合计 | | **108** | 与 §0 的 108 相等，仅拆分口径变了 |

**abnormal 侧同因拆分（§0 的 42）**：A1 有意豁免 **26**、A2 能力不足 **16**，合计 42。
**核对**：显式 `matlab:false` 共 94 例 = 68（E1）+ 26（A1）；graphics 强制降级共 56 例 = 40（E2）+ 16（A2）。

**我 05:0x 给 Leader 的短消息里写的「52 + 56」是错的**（错因：用 `94 − 42` 算，把 abnormal 的 26 误当成 42 减掉了）。以本节 68 + 40 为准。

### 8.2 桶和恒等式（正式口径，脚本派生，`EXPECT == ACTUAL`）

```
登记 3,248 = 带数值断言 2,221
           + compare 空      0
           + SKIP          108   (E1 68 + E2 40)
           + abnormal      919   (无对照 42 = A1 26 + A2 16；有对照 877)
IDENTITY_HOLDS = True      (2,221 + 0 + 108 + 919 = 3,248)
执行数 = 登记 3,248 − SKIP 108 = 3,140
```

- **执行数 3,140**（abnormal 计入执行、不计入数值断言）。
- 今后任何「3,248 例通过」的说法一律改为「**2,221 例带数值断言**」；「3,140 例执行」也不等于通过，其中 919 例只提供「报没报错」一个自由度。

### 8.3 收口表述（两处，照 Leader 要求）

1. **imnoise 新增 6 格**：`分母 +6、判别力 +0`。**从「本轮判别力提升」中摘出**（`REPORT` §3 已逐格判定：4 格 SKIP、2 格 PASS-unchecked、执行断言 0 条）。
2. **撤豁免离线红清单**：结论句固定为「**静态归约、未编译**，红/不红均为**推断**，非已证」。产物 `…-exempt6-impact\offline-red\{WITHDRAW-EFFECT.md, redlist.out.txt}`。
