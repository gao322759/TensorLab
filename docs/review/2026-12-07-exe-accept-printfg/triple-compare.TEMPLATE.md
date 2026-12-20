# 受验 exe 三元组：numeric 自报 × platform 独立复算 —— 比对表（模板，字段留空）

- 单号：`TL-EXE-ACCEPT-PRINTFG`
- 构建身份：**build3**（`cargo build -p tl-cli`，默认并行、零环境变量，日志前缀 `k1_`）
- 跑前锚点（2026-12-07 20:18:1x 实测，取数时 `cargo/rustc/link/tensorlab/MATLAB/node` 全空）：
  `target\debug\tensorlab.exe` = **180,701,184 B** / **`A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE`** / mtime **`2026-12-07 18:23:54`**
- 复算前置条件（**不满足则不取数、改约时间**）：`cargo` / `rustc` / `link` / `rust-lld` **进程全空**
  —— 注意：跑 `Get-Process` 只是必要条件，不是"是否在构建"的充分判据；成对看 `k1_*` 日志与 `cargo` 进程（见团队约定 §7 与 Leader 2026-12-07 20:22 的口径）。
- **日志目录前置（2026-12-07 20:42 新增，坑 42）**：先打 `TEMP=$env:TEMP` 与 `(Get-Item -LiteralPath $env:TEMP).FullName`，**日志目录以解析值为准**；本机解析值 = `F:\软件开发\UAVWallOBSTCLsMonitor\.tmp_user`（8.3 短名 `f:\软件开发\UAVWAL~1\TMP_US~1`），**不是** `C:\Users\admin\AppData\Local\Temp`。禁止硬编码后者——本日三方曾据此误判"日志不存在"。

| 项 | numeric 自报 | platform 独立复算 | 一致? |
|---|---|---|---|
| bytes | <待填> | <待填> | <待填> |
| sha256 | <待填> | <待填> | <待填> |
| mtime | <待填> | <待填> | <待填> |
| LastWriteTime（全精度） | <待填> | <待填> | <待填> |

## 判定

- [ ] **sha256 ≠ `A9E30D42…D34D6EE`**（跑前锚）⇒ build3 有产出；
      相同 ⇒ **判「build3 未产出」⇒ STOP**，不进 P1–P9、不进 88 条复跑（硬线）
- [ ] 比对结论：**逐项一致** / **不一致（差异项：<待填>）**

## 原始回显（原文粘贴，不转述）

```
<待填：Get-Process 结果 + Get-Item / Get-FileHash 输出原文>
```
