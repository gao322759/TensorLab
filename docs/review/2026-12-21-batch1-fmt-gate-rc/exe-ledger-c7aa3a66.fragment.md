# exe 台账片段：`C7AA3A66…436B9D`（**已按用户确认追加，本文件转为存档**）

> **状态：已于 2026-12-21 按用户确认追加进 `docs/testing/exe-ledger.md` 主表末行**（只追加 1 行、未改任何既有行，未提交、未推送）。
> 本文件保留为**追加前的工作底稿与溯源记录**，不再作为"待确认提案"使用；台账正文以 `docs/testing/exe-ledger.md` 为准。
> 用户同时裁掉原 §5「复采 sha」一步：**不做复制后 sha 复核**，`固化方式 = copied (no -Force)` 以用户回传为准。
> 数据来源：用户 2026-12-20 本机验收回传（HEAD `466f6bec274c627d68fab756ee85646eda0eb7c9`、main、tracked diff 空）
> —— 与 `docs/testing/artifact-freeze.md` §1 的固化命名规则逐项吻合。
> 补全：2026-12-21，platform-eng-lead。**云端沙箱没有这颗 exe**，故本组未复采任何字节；下列数值全部转引用户回传，转引关系逐格写在 §3。

## 1. 可直接追加的主表行

追加位置：`docs/testing/exe-ledger.md` §台账 表末行之后（`1A523765…` 那行之后）。

| SHA-256 | 字节 | mtime（+08:00） | 产出方 | 产出命令 | 树状态（含未验证补丁） | 固化副本 |
|---|---:|---|---|---|---|---|
| `C7AA3A66B5CFFEA0F1F49EE71B1F400C2F02B6EB225C98A02D391A3E89436B9D` | 180,810,752 | 2026-12-21 01:15:34 | 用户 Windows 权威树（本机构建，2026-12-20 验收回传） | `cargo build -p tl-cli`（rc=0，耗时 1304.1s；回执只记命令与 rc，未记 `-j` / clean / env 开关） | HEAD `466f6bec274c627d68fab756ee85646eda0eb7c9`（main）的跟踪树：采集开始时 tracked diff = 0；未跟踪 `.trae/`、`acceptance-return/`、`docs/review/2026-12-20-windows-acceptance/` 三个目录均非编译输入（不进 rustc 输入面）。**不含** 2026-12-21 的 fmt 修复（7 文件纯格式：`cargo fmt --all -- --check` 由 rc=1 变 rc=0，断言与字符串字面量计数前后全等）⇒ 本颗的 fmt 门禁为**红**（rc=1，31 处/7 文件），引用本颗时不得把 fmt 绿归因于它 | `target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe`（copied，无 `-Force`） |

## 2. 解析自检（按 `tools/gates.ps1` 的**真实**判据核对，不是"看起来像"）

`Invoke-Asserts` 的实际取数逻辑：`Get-Content -Encoding UTF8` → 只收 `^\s*\|` 开头的行 → `Trim('|').Split('|')` →
`$cells.Count -lt 7` 跳过 → **第 1 列去反引号、转大写后与 `Get-FileHash` 的 SHA 全等**才算登记；
登记后还要过 fail-closed 检查：树状态格命中 `unknown` / `unverified` / `未验证` / `未登记` / `未知` / `tbd` / `?` 任一 ⇒ 判 `INCONCLUSIVE`。

| 判据 | 本行实际 | 结论 |
|---|---|---|
| 第 1 列为**连续 64 位**十六进制 | 64 字符，全为 `[0-9A-F]` | 可匹配 |
| 行首 8 位 = 固化文件名里的 `sha8` | `C7AA3A66` ↔ `tensorlab-c7aa3a66-…` | 命名自洽 |
| 列数 ≥ 7 | 7 列（`Trim('|')` 后 `Split('|')` = 7） | 不被跳过 |
| 树状态格无 fail-closed 标记 | 7 个标记逐个检索：命中 0 | 可判「已知」 |
| 台账内是否已有该 SHA | 全文检索 `c7aa3a66` / `C7AA3A66` 命中 **0** | 属新增行，不覆盖 |

**自检已实跑**（`verify-ledger-fragment.ps1`，pwsh 7.4.6，逐字复刻上面那段取数逻辑，原文 `stdout/verify-ledger-fragment.txt`）：

```text
ledgerFound = True
cells       = 7
c0Len       = 64
treeHits    = (none)
treeKnown   = True
```

⇒ 追加后 `-Stage asserts` 能认出这颗 SHA，且树状态不会被 fail-closed 判成未定。

## 3. 逐格溯源（哪一格来自哪句话）

| 格 | 值 | 来源 |
|---|---|---|
| SHA-256 | `C7AA3A66…436B9D` | 用户 2026-12-20 验收回传的完整 SHA（本组沙箱无该 exe，未复采） |
| 字节 | 180,810,752 | 用户回传（与 `artifact-freeze` §1 的 `Length` 口径一致） |
| mtime | 2026-12-21 01:15:34 | 用户回传（`+08:00`，本机时间口径） |
| 产出方 | 用户 Windows 权威树 | 用户回传：权威开发树为本机 `F:\软件开发\TensorLab`；本轮由用户本机执行构建 |
| 产出命令 | `cargo build -p tl-cli`，rc=0，1304.1s | 用户回传逐字命令与耗时 |
| 树状态 | HEAD `466f6be…`（main），tracked diff = 0，3 个未跟踪目录非编译输入 | 用户回传的 HEAD 全 SHA、分支、`git status` 口径 |
| 固化副本 | `target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe`，copied 无 `-Force` | 用户回传的固化路径与固化方式 |

## 4. 附注（随本行一起引用，**不**写进表格单元）

1. **mtime 两口径不可区分**：固化文件名后缀 `20261221-011534` 与源 mtime `01:15:34` 同值（`Copy-Item` 保留源 mtime），沿用台账 `L-1` 的口径提醒。
2. **固化方式 = `copied (no -Force)`**：符合 `artifact-freeze.md` §1「不得覆盖已有副本」。但回执**未附**「复制后复采 sha 并断言与源相等」那一步；若要把它升格为「可回取的权威副本」，建议补一次 `Get-FileHash` 双向比对（命令见 §5）。
3. **本颗与本批 fmt 修复的关系**：`c7aa3a66` 构建于 2026-12-21 01:15:34，**早于**本批 fmt 修复（同一 HEAD 上的纯格式改动）。因此这颗 exe 是「fmt 门禁为红」的那一代，**它的存在不改变** `cargo fmt --all -- --check` 由 rc=1 → rc=0 这一事实，反之也不得拿 fmt 修复去解释它的任何行为差异。
4. **行为基线**：2026-12-20 在本颗上的验收结论（fmt rc=1 / 7 文件 31 处、`gates.ps1` 自检因原生 rc=101 强制 rc3、台账缺本行）正是本批修复的输入；修复证据见同目录 `raw/` 与 `stdout/`。
5. **本组未复采**：云端沙箱无 Windows 权威树、无该 exe，故本片段**不含**任何由本组实测的字节数 / mtime / SHA（避免"转引被误读成实测"）。

## 5. 若要把副本升格为权威（可选，一条命令）

```powershell
# 活体与固化副本必须同 SHA；不同 ⇒ 固化时 exe 仍在被写，该副本作废（artifact-freeze §1）
Get-FileHash 'target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe' -Algorithm SHA256 |
  Select-Object -ExpandProperty Hash
# 期望：C7AA3A66B5CFFEA0F1F49EE71B1F400C2F02B6EB225C98A02D391A3E89436B9D
Get-Item 'target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe' |
  Select-Object Length, @{n='mtime+0800';e={$_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')}}
# 期望：180810752 / 2026-12-21 01:15:34
```

## 6. 确认结论（2026-12-21，已执行）

| # | 事项 | 结论 |
|---|---|---|
| 1 | 是否追加进 `docs/testing/exe-ledger.md` | **已追加**（2026-12-21，主表末行；`git diff --numstat` = `1 0`，行数 165→166（`wc -l` 口径）；未提交、未推送） |
| 2 | 树状态格的措辞 | 按「树身份已知 + 未跟踪目录非编译输入 + 不含 fmt 修复」照录；逐补丁清单仍**未**由本片段代填 |
| 3 | 是否补 §5 的复采 sha | **用户裁定：不做**。`固化方式 = copied (no -Force)` 以回传为准；§5 命令仅留作日后需要时的手边工具 |

## 7. 与「只追加」规则的相容性

- 本行是**新增行**，不改任何既有行（`c7aa3a66` 在表内命中 0）。
- 若日后树状态需要修订，按 `E-1…E-10` 惯例**追加 `E-11` 更正条**，不覆盖本行。
- 若该 exe 被重建覆盖（`target\debug\tensorlab.exe` 换了 SHA），**不要**改本行 —— 按 `artifact-freeze` §1「只增不改」另存新副本、新开一行。
