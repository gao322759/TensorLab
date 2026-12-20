# 受验 exe 三元组：numeric 自报 × platform 独立复算 —— build3 实测回填

- 单号：`TL-EXE-ACCEPT-PRINTFG`
- 构建身份：**build3**（cmd 版：`cmd /v:on /c "cargo build -p tl-cli > k1_out.txt 2> k1_err.txt & echo !ERRORLEVEL! > k1_exitcode.txt & echo done > k1_all_done.txt"`，`cmd` PID 1220 → `rustup` 15072 → `cargo` 18104）
- 复算时刻：**2026-12-07 21:17:0x**（`Get-Process cargo,rustc,link,rust-lld` ⇒ **PROC_COUNT=0**，进程列表为空 ⇒ 稳定快照前提成立；构建窗口已关闭，取指纹合法）
- 跑前锚（2026-12-07 20:18:1x 实测）：180,701,184 B / `A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE` / mtime `2026-12-07 18:23:54`

| 项 | numeric 自报 | platform 独立复算 | 一致? |
|---|---|---|---|
| `target\debug\tensorlab.exe` bytes | 180,756,480 | **180,756,480** | 一致 |
| 同上 sha256 | `614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457` | **`614F2B43F23AB873029253778D60CF1874BBFB738297CCB714EFBD19CEFEA457`** | 一致 |
| 同上 mtime | 21:11:12 | **`2026-12-07 21:11:12`（全精度 `21:11:12.646`）** | 一致 |
| `target\debug\deps\tensorlab.exe` bytes / sha | 同 bytes / 同 sha | **180,756,480 / `614F2B43…FEA457`（全精度 `21:11:12.646`）** | 一致 |
| `target\debug\deps\tensorlab.pdb` bytes / mtime | 1,147,015,168 / 21:11:17 | **1,147,015,168 / `2026-12-07 21:11:17`** | 一致 |

## 判定

- [x] **sha256 ≠ `A9E30D42…D34D6EE`**（跑前锚）⇒ build3 有产出
- [x] **size 差 = 180,756,480 − 180,701,184 = +55,296 B**（与 Leader 预期差值一致）
- [x] **mtime `21:11:12` 晚于起跑 `20:41:03`**
- [x] 比对结论：**逐项一致** ⇒ 通关（进入 P1–P9 的前置条件之一）

## 硬链接判定（numeric 未做）

`fsutil hardlink list` 对两条路径输出**同一组两条路径**：

```
\软件开发\TensorLab\target\debug\tensorlab.exe
\软件开发\TensorLab\target\debug\deps\tensorlab.exe      ← 对 ..\tensorlab.exe 查询
\软件开发\TensorLab\target\debug\tensorlab.exe
\软件开发\TensorLab\target\debug\deps\tensorlab.exe      ← 对 deps\tensorlab.exe 查询
```

⇒ 二者**共享同一文件记录（同一 inode）**，结论：**硬链接**（非复制、非不确定）。**后果：改任一路径即两处同时变化**；两处 bytes/sha/mtime 全等是机制必然，不构成"两次独立产出"。

## 收口产物（终值一次取齐，先取三元组后读内容）

| 文件 | bytes | mtime（全精度） | sha256 |
|---|---|---|---|
| `k1_out.txt` | **0** | `20:41:03.041` | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`（空文件） |
| `k1_err.txt` | **5,138** | `21:11:27.894` | `A6BD0F3033543FC3E469483108C34B9C20CAC8AA5EA03317D9854752D4EAF7A5` |
| `k1_exitcode.txt` | **5** | `21:11:29.982` | `F0CD2BE81098275C345E58CA0CEF5486272045A97FCAAAFEB7D3FD8C9A8E9588` |
| `k1_all_done.txt` | **8** | `21:11:29.983` | `59450696618A55D09CD8110B2A6191A4DE8458DA35F41A4112C3D408DB9D6CC0` |
| `k1_meta.txt` | **MISSING** | — | — |

- `k1_exitcode.txt` 原始字节：**`30 20 20 0D 0A`（5 B，文本 `0  ` + CRLF）** ⇒ 内容为**纯数字 0**（尾随 2 个空格来自 `echo !ERRORLEVEL! ` 的空格），**退出码证据充分，exit=0**。
- `k1_all_done.txt` 原文：`done  `（8 B）⇒ **只证明 cmd 流水跑完，不是退出码**。
- **mtime 顺序校验**：`k1_exitcode` `21:11:29.982` **早于** `k1_all_done` `21:11:29.983`（差 1 ms）⇒ 符合 cmd 的 `& echo !ERRORLEVEL! > exitcode & echo done > all_done` 顺序执行 ⇒ **同一 cmd 写出的**，判别式通过。
- **`k1_meta.txt` 不存在** ⇒ 无双写者，**cmd 版单写者确认**（ps1 版判别式只用于 A2）。
- `k1_out.txt` 为 **0 B 属正常**（cargo 进度与结果写 stderr）。

## elapsed（派生值，非脚本记录）

`k1_all_done.txt` `.983` − `k1_out.txt` `.041` = **1,826.942 s = 30 m 26.9 s**（取整 **1,827 s**）。
- 与 numeric 自报 `Finished dev profile ... in 30m 24s`、派生 `elapsed=30m26s` **同向一致**（`30m24s` 是 cargo 自身计时，`30m26.9s` 是"cmd 起跑 → 流水收尾"含启动与收尾开销）。

## 中途读数处置（按坑 40）

构建期间曾出现的 `k1_err` 中途字节数（本组 4,477 B @20:54:06；numeric 4,429 B @20:54:18）**相互矛盾 ⇒ 一律不作证据、不判对错**；本页只认上表终值一次读数。

### 机制补正（2026-12-07 21:18 Leader 指出：不是"途中态"，是"写者持句柄 + 读法差异"）

两个**独立成因**，性质不同、防法不同，不可混成一句"途中态"：

- **(a) 写者持句柄 ⇒ 对象在变**：`k1_err` 由 cargo/rustc 子进程持续追加，任何时刻读到的都只是当时的前缀；"早读 < 晚读"是常态。
- **(b) 读法差异 ⇒ 读数不稳**：写入侧有缓冲（stderr 重定向到文件时不是每次 write 都立即刷新），读取侧又有多种口径（`.Length` / `Get-Content` 行计数 / `ReadAllBytes`），**同一逻辑内容可给出不同字节数**，极端情况下出现"晚读反而更小"。
- **两者防法不同**：(a) 靠**收口后一次取齐**（等 `k1_all_done` 落地、进程数为 0 再取）；(b) 靠**统一读法**（只用 `Get-Item .Length` + `Get-FileHash` 一次取齐，不用 `Get-Content` 反推字节）。中途读数**两者都沾**，故一律排除；**不据此判谁错，更不得据此推断"某方数据造假"**。
