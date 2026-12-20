# R12 补充应答（Leader 06:58 三项要求）—— 结论不动：NO-GO

> 窗口内未再跑任何新探针，只写文件；写完待命。

## 1 与 numeric 的 5 格逐格并排 → 5/5 一致，无一处对不上

| 格 | numeric 声明（其报告 §2） | 我的同状态格（本报告 §11.2） | 判定 |
|---|---|---|---|
| N1 `y=[numel(lastwarn()) isempty(lastwarn())]` | 期望 `[0 1]` → 实测 `[1 0]` | **L4**（同写法，裸 `lastwarn`）→ `y1=1 y2=0` | **一致** |
| N2 `y=[numel(m) numel(id)]` | 期望 `[0 0]` → 实测 `[1 1]` | **L5** → `[1 1]` | **一致** |
| N3 `y=[numel(o) strcmp(class(o),'char')]` | 期望 `[0 1]` → 实测 `[1 0]` | **L3**：`numel_o=1`（**直测**）+ `class_o=string` ⇒ 第二位 `0`（**推导**） | **一致**（口径已标） |
| B1 警告后清空再读 | 期望 `[0 1]` → 实测 `[1 0]` | **L3**（`numel=1/isempty=0`）+ **A5**（清空后双输出文本为空） | **一致**（我用 numel/isempty 两量表达同状态） |
| B2 `y=[isempty(m) isempty(id)]` | 期望 `[1 1]` → 实测 `[0 0]` | **L1** `isempty_m=0 isempty_id=0`；清空态同值 `0 0` | **一致**（它未注明状态，两态在 TL 同值） |

两处口径差异（N3 第二位为推导；B2 未注明状态）已摊开写进表内，不各自记一笔。

**归因成立**：numeric 源码侧（`warning.rs:353,1115` 存 `(identifier,message)` vs `lastwarn.rs:200` 按 `(message,identifier)` 解包；`:203-207` 返 `Value::String`）与我行为侧打出的形态（位次反 + 1×1 string 五格全反）一致 ⇒ 可作独立证实写入 K89 与 META-RULES「自洽陷阱」条。

## 2 零回归指名道姓（同一脚本、同一命令形态，只换锚）

| 侧 | 文件（真实相对路径） | bytes | sha256 |
|---|---|---|---|
| r12 | `.tmp\r12\warn_only_r12.out.txt` | **486** | **`2C4F6820C1707A930790459708128B4E63038ACF733731F10ADBBCCE0FE60B11`** |
| r11 | `.tmp\r12\warn_only_r11.out.txt` | **486** | **`2C4F6820C1707A930790459708128B4E63038ACF733731F10ADBBCCE0FE60B11`** |
| r12 | `.tmp\r12\warn_only_r12.err.txt` | 166 | `F5A9FDB8BDCAB20AB94E9005D9F8F75F6483988C548188A0E6D7696AC59387C3` |
| r11 | `.tmp\r12\warn_only_r11.err.txt` | 166 | `D58AEB9670AEAE4304269B08565B2078E0ED1BA4368CA490777BD81F2212F157`（**仅第 7 行 `[VM 39.0 ms]` vs `[VM 48.0 ms]` 不同**） |
| r12 | `.tmp\r12\warn_edge_r12.out.txt` | **130** | **`A9E5D530F13A7FA5A02FF4D04B15AED1BE7849D75E8678C1B314C3DDB28D6F29`** |
| r11 | `.tmp\r12\warn_edge_r11.out.txt` | **130** | **`A9E5D530F13A7FA5A02FF4D04B15AED1BE7849D75E8678C1B314C3DDB28D6F29`** |

**边界不许说宽**：零回归覆盖 16 格 W（含子格）+ 3 格 X，**不含** lastwarn 侧任何格（r11 无该功能）。

## 3 报告七元 + 覆盖/未覆盖

- `docs\review\2026-12-11-l2-l7-lastwarn-wire\REPORT-LASTWARN-R12.md` = **37,047 B / `84DC7BFEF1FDAAF0B7E1634A78C526A359CAE802FEF0DCDFD6BEE82AEC4E972A` / LF 431 / CR 0 / LONE_CR 0 / 无 BOM / 06:59:05**。§1–§10 原样未动，补齐内容全部以 §11 / §13 追加（R8）。
- `docs\review\2026-12-11-l2-l7-lastwarn-wire\R12-LASTWARN-BASELINE-TABLE.txt` = **7,390 B / `A09B608BAA27ECE150FD6AA83AD3E591CB4104926B26080D929307412C6C13DC` / LF 126 / CR 0 / LONE_CR 0 / 无 BOM / 06:58:47**。
- §13.3 已把您点的三条并入「没覆盖」：**跨 run 只作观测未下结论**、**多行 message 未覆盖**（探针文案全单行，`\n` 串的 lastwarn 记录 / `strcmp` / `numel` 一格没测）、**桌面端未验证**（只跑 CLI，Tauri/MCP 不推断）。

## 4 r13 prep 状态

1. **参数化已完成**：`.tmp\r12\run_probe.ps1` 为唯一驱动，**exe 只能由 `-Exe` 传入**，脚本与 `.m` 内不写死任何 exe 名；自动打印 `EXE|名|bytes|sha256|mtime` 与 `EXITCODE|<Tag>|<code>`，锚被换掉会立刻现形。r13 复跑只需 `-Tag r13 -Exe <r13 锚>`。
2. **r12 基线已落盘**：见上 `R12-LASTWARN-BASELINE-TABLE.txt`，锚身份 `B68AA427…`，每格固定 `CELL|<格号>|<探针>|<观测量=值>`，含 A/B/C/D/E + L05 + P7 + arity + W/X + MATLAB 真值段 + r11 可比段；`EXPECT_R13` 段只抄 numeric 期望原句并注明来源，**实测段无一个推算值**。
3. 两个踩坑（r13 复用必看）：本机执行策略 Restricted ⇒ 必须 `powershell -NoProfile -ExecutionPolicy Bypass -File run_probe.ps1 …`；驱动脚本必须 ASCII-only + 路径由 `$PSScriptRoot` 推导（首版写死中文默认路径被 PS 5.1 按 ANSI 解析成乱码，误建目录经核查未建成）。

## 5 待命

在 r13 关窗通知到达前不跑任何探针（窗外跑会与正在链接的产物混淆、占并发位）。
