# 2026-12-08 下半场纪律/坑登记 + LAYER 补充实测 交付报告

> 单号：`TL-NOTES-PM-20261208`（owner = platform-eng-lead）
> 时间：2026-12-08 22:5x（+08:00）
> 范围：只做文档登记与实测补证。**未改源码、未跑 cargo、未碰 `target\`（numeric 的 `cargo test` pid 3684 在本轮期间运行）**，未改任何尺子/用例/断言。

---

## 一、交付物

| # | 对象 | 动作 |
|---|---|---|
| 1 | `docs\kernel-notes.md` | **中段插入** 一节 6 条（①坑45③ / ②中段插入三件套 / ③201B 结论 / ④尺子风险+证据三元组 / ⑤工具与文档不一致 / ⑥坑46），原内容逐字未动 |
| 2 | `docs\review\2026-12-08-stderr-double-write\LAYER.md` | **文末追加** §9（`resume` + MCP 实测，覆盖原 §5 两条"未实测/未验证"） |
| 3 | 本报告 | 三元组与三件套留痕 |

---

## 二、`kernel-notes.md`：改前 / 改后 + 中段插入三件套

**改前（BEFORE）**：75,948 B / **533 行（口径B）** / LF 533 / CR 0 / 末字节 `0x0A` / sha256 `6B07FB6BBEF2B95DACEEB154AD97C7EB40846AE3167520CE08AB8F3564CB370A`

**中段插入三件套**：
1. **插入偏移 = 75,747**（字节索引；即原 L530 `## 参考文档` 行首。校验：该偏移前 LF 计数 = **529**，与该行号一致；偏移处字节序列 = `## 参考文档\n`）
2. **插入段 = 4,833 B / 46 LF / sha256 `C53DC05539BA4B7530A31F6071CB61F6E115993CD9C538C1114A1CD7949DBCB1`**
3. **删除 `[75,747, 80,580)` 后重建 sha256 = `6B07FB6BBEF2B95DACEEB154AD97C7EB40846AE3167520CE08AB8F3564CB370A` = 改前值** ⇒ `REBUILD_EQUALS_ORIG=True`，旧版可由新版逐字节复现

**改后（AFTER）**：**80,781 B / 579 行（口径B） / LF 579 / CR 0 / 末字节 `0x0A` / sha256 `94A22D5D00693B12A2C6AF2D153620A117A966EEB1B87A8665D50F70F6FB40D6`**
尺寸闭合：75,747 + 4,833 + 201 = **80,781**（post 段 201 B = 原尾部 L530–L533）✓

**结构校验**：全部原 `##` 级标题保留（L7/L16/L23/L62/L70/L80/L85/L91/**L576 `## 参考文档`**），仅新增 L530 一节；边界 L528（坑45 末句）→ L529 空行 → L530 新节 → L575 空行 → L576 `## 参考文档` ✓

**字符完整性（按坑 44：靠码位、不靠目视）**：插入段内 `U+21D2`(E2 87 92) = **8** 个、ASCII `?`(0x3F) = **0** 个、`U+FFFD` = **0** 个；全文件 `U+21D2` = 92 个。控制台把 `⇒` 显示成 `?` 属 **GBK 显示侧**，文件字节正确。

---

## 三、`LAYER.md`：纯文末追加 §9

| 状态 | bytes | 行(B) | LF | CR | 末字节 | sha256 |
|---|---:|---:|---:|---:|---|---|
| BEFORE | 15,889 | 220 | 220 | 0 | `0x0A` | `E77A883AC325BB85E36A27A8289642B58FE8C7D3825BB0F2F59A2DD423E961BC` |
| AFTER | 19,719 | 287 | 287 | 0 | `0x0A` | `12CAC9BE4D3279C9DBAE131FAA4DCCE601B219BB35AB26259DE3B0240BB5B2D2` |

追加 **3,830 B**；**`PREFIX_IDENTICAL=True`**（逐字节前缀校验通过 ⇒ 纯追加，未改旧内容）。
BEFORE 值与 Leader 22:31 复核值逐字符一致。

---

## 四、补充实测（把 §5 两条"未实测/未验证"压成直接证据）

### 4.1 `resume` 路径：**双写 2 次**（原为"按源码推定"）

先 `snapshot s.tlsession ok_y2.m`（`y = 2;`）得会话文件 392 B / `A0122FDDA9F87516EF497D788EBF875BCB6CA8BA1D053ACE60E140E7183D79B1`；再 `resume s.tlsession err1.m`（`x = 1 +;`）。

| tag | exit | outB | errB | errSHA |
|---|---:|---:|---:|---|
| `RS_SNAPSHOT_OK` | 0 | 0 | 80 | `1621A7778E7184CF76757036EF046CE2D290F64ABE647BE4DA1D489C635016E6` |
| **`RS_RESUME_ERR`** | **1** | **0** | **227** | `8E27191F3384507674F815B44D276E89FA6CF6F44DDE6F9BB215EFDAF80F1D57` |

stderr 原文：`workspace restored from …(392 bytes)` / `Error: Syntax error at position 7: …` / `[VM 1.6 ms]` / 同句重复 ⇒ **核心串 2 次、`[VM]` 居中**，与 `run`/`snapshot` 同构 ⇒ ② 在 `resume_and_run :232-236` 生效。

### 4.2 MCP 路径：**0 次 `eprintln`**（原为"未验证"）

二进制 `target\artifacts\tl-mcp-server-index-overrun-4338ff18-20261208-200214.exe`：mtime 2026-12-08 20:02:14.409 / 180,564,480 B / `4338FF183F98D864683BBC76F0543F8D5FC4752E58735071397428CB7A2A1040`（复制到 `C:\tl-dw` 后 `IDENTICAL=True`；**与 CLI `2A1078CE` 不同产品，三元组单列**）。

JSON-RPC 三条输入（`initialize` + `tools/call eval error('boom_repl')` + `tools/call run err1.m`）：

| exit | outB | **errB** | errSHA |
|---:|---:|---:|---|
| 0 | 366 | **0** | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`（空文件） |

stdout 三条（原文）：`id=1` initialize 结果、`id=2` `{"text":"ERROR: boom_repl\n","type":"text"}`、`id=3` `{"text":"ERROR: Syntax error at position 7: …\n","type":"text"}`。
⇒ 错误走 `result[].text`（前缀 `ERROR: `，与 CLI 的 `Error: ` 不同），**stderr 恒 0 字节**。源码佐证：`apps\tl-mcp-server\src` 全目录 grep `eprintln|println|print!` **零匹配**。

### 4.3 全路径终表（无推定残留）

| 路径 | 核心串次数 | errB | 级别 |
|---|---:|---:|---|
| `run` | 2 | 164 | 实测 |
| `snapshot` | 2 | 164 | 实测 |
| `resume` | **2** | 227 | **实测（本轮新增）** |
| REPL 单行错 | 1 | 134 | 实测 |
| REPL 3 行 | 1（2 个 `[VM]`） | 147/148 | 实测 |
| 超时 | 1（另一行文案不同） | 98 | 源码 + 上游 raw |
| **MCP** | **0** | **0** | **实测（本轮新增）** |

⇒ ② 只在三个 `*script` 子命令生效；① 是四路径共用；MCP 两条都不经。**层归属结论不变：L8 CLI 内部，不在 runtime。**

---

## 五、过程瑕疵（自曝）

1. **PS 5.1 编码坑今日第 4 次**：`run_mcp.ps1` 首版把项目路径写成中文字面量，PS 5.1 按 GBK 解析 `.ps1` ⇒ 路径变 `F:\杞�浠跺紑鍙慭TensorLab`，MCP 首跑作废（那 89 B stderr 是 cmd 报"不是内部或外部命令"，非 MCP 输出）。改 `$PSScriptRoot` 推导 + 全 ASCII 后成功。**已按 Leader 指示并入坑表待办（现在不单独追加任务）。**
2. 6 条登记内容的写入采用"外部 UTF-8 文件 + PowerShell 字节拼接"而非 PS 字面量，正是为规避同一坑；`⇒` 码位实测完好（8 个，0 个 `?`）。
3. 报告内 `kernel-notes.md` 改后三元组只写在本报告，**不在 `kernel-notes.md` 内自记**（坑 40 推论 (c)：活文件不记自身指纹）。

---

## 六、结论

**GO-WITH-RISK** —— 6 条登记已按"只增不改"落盘并有三件套自证；`resume`/MCP 两条从推定升为实测，全路径无残留推定。风险仅一条且已登记：`toolbox_compare.mjs` 的安全性隐式依赖 `parseOutput` 无 else 兜底（不改 runner）。
