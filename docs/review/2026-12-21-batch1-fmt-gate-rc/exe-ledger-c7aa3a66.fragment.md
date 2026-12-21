# exe 台账片段：`c7aa3a66`（**提案，待用户确认后追加**）

> **状态：未写入台账。** 本文件只是按 `docs/testing/exe-ledger.md` 的「台账」表列定义与
> `docs/testing/artifact-freeze.md` §1 的固化命名规则生成的**待确认片段**；本次**没有**改动
> `docs/testing/exe-ledger.md`（该表**只追加、不覆盖**）。
>
> 数据来源：用户 2026-12-20 本机验收回执 —— HEAD `466f6be`、exe 短 SHA `c7aa3a66`、
> 180,810,752 B、mtime `2026-12-21 01:15:34 +08:00`、固化路径
> `target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe`。
> 生成：2026-12-21，platform-eng-lead（云端沙箱**没有**这颗 exe，故第 1 列无法由本组复采）。

## 1. 可直接追加的主表行

追加位置：`docs/testing/exe-ledger.md` §台账 表末行之后。

| SHA-256 | 字节 | mtime（+08:00） | 产出方 | 产出命令 | 树状态（含未验证补丁） | 固化副本 |
|---|---:|---|---|---|---|---|
| `<待填：64 位十六进制，见 §2>` | 180,810,752 | 2026-12-21 01:15:34 | `<待填>` | `<待填>` | `<待填>`：用户回执记 HEAD `466f6be`；**构建时刻是否零未提交改动待构建方确认**。**不含** 2026-12-21 的 fmt 修复（7 文件纯格式改动，`cargo fmt --all -- --check` 由 rc=1 变 rc=0，无语义变化，见 `../2026-12-21-batch1-fmt-gate-rc/fmt-7files.patch`）。 | `target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe` |

填完预期形态（把三个占位符替换成实测值后与本行逐字对齐）：

```markdown
| `C7AA3A66…（共 64 位）` | 180,810,752 | 2026-12-21 01:15:34 | <构建方> | <逐字命令行> | <树状态：含哪些补丁 / 哪些未验证> | `target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe` |
```

## 2. 为什么第 1 列不能用 `c7aa3a66` 顶替（硬约束，不是格式洁癖）

- `tools/gates.ps1 -Stage asserts` 按**第 1 列**匹配 SHA：`$c0 -eq $sha.ToUpper()`，而 `$sha` 来自
  `Get-FileHash` 的**完整 64 位**大写十六进制。短 SHA 8 位**永远匹配不上** ⇒ 门禁会判
  `INCONCLUSIVE`「该 SHA 未登记」—— 也就是「登记了等于没登记」。
- 台账 §解析约定 原文：「SHA 必须写成**连续 64 位十六进制**（不要为了排版插入空格或 `<br>`，否则
  `gates.ps1` 取不到第 1 列）」。
- 本组在云端沙箱内**没有**这颗 exe（构建树在用户 Windows 机器上），因此**不能**用别的文件算一个
  SHA 填进去 —— 那属于伪造证据。

## 3. 取全 SHA 的命令（在持有该 exe 的机器上跑，两行都要）

```powershell
# ① 活体与固化副本必须同 SHA（不同 ⇒ 固化时 exe 还在被写，副本作废，见 artifact-freeze §1）
Get-FileHash 'target\debug\tensorlab.exe' -Algorithm SHA256 | Select-Object -ExpandProperty Hash
Get-FileHash 'target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe' -Algorithm SHA256 | Select-Object -ExpandProperty Hash
# ② 字节 / mtime 复核（与回执 180,810,752 B / 2026-12-21 01:15:34 对账）
Get-Item 'target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe' |
  Select-Object Length, @{n='mtime+0800';e={$_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')}}
```

## 4. 待用户确认的 4 项（缺任一项，按台账规则该行不可作为证据）

| # | 待确认项 | 缺失后果（台账 §使用规则 2 / 4） |
|---|---|---|
| 1 | **完整 64 位 SHA-256** | 第 1 列无法匹配 ⇒ `asserts` 判 `INCONCLUSIVE(rc=3)`，与「未登记」等价 |
| 2 | **产出方**（谁构建的） | 三元组缺一 ⇒ 不可作为任何证据的承载物 |
| 3 | **产出命令**（逐字命令行，如 `cargo build -p tl-cli`，含是否 `-j` / 是否 clean / 是否有 env） | 同上 |
| 4 | **树状态**（含哪些补丁、哪些**未验证**） | 树状态为空 ⇒ `gates.ps1` 按 fail-closed 判 `INCONCLUSIVE` |

## 5. 与「只追加」规则的相容性

- 本行是**新增行**，不改任何既有行；`c7aa3a66` 在表内**尚不存在**（已核：全文检索 `c7aa3a66` 命中 0 处）。
- 若日后发现这颗 exe 的树状态需要修订，按 E-1…E-10 惯例**追加 `E-11` 更正条**，不覆盖本行。
- 若这颗 exe 已被重建覆盖（`target\debug\tensorlab.exe` 换了 SHA），**不要**改本行 ——
  照 artifact-freeze §1「只增不改」另存新副本、新开一行。
