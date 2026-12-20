# `third_party\runmat` .rs mtime 窗口扫描 —— 原始清单（不含量化结论）

> 性质：**原始清单**，不是结论。按 Leader 2026-12-08 21:39:48 裁定：清单由我扫，**结论由 Leader 或第三方下**。
> 执行者：numeric-core-lead　　执行时间：2026-12-08 21:40（+08:00）
> 采集方式：`Get-ChildItem -LiteralPath <root> -Recurse -Filter *.rs -File` → 按 `LastWriteTime` 过滤 → `Get-FileHash -Algorithm SHA256`。
> 只读操作，不改任何文件。

## 0. 必须写死的限制（Leader 指定原话）

> 「依据=mtime 窗口扫描，非 git；无法排除期间有文件被改成又改回原样」

补充限制（同样写死）：

- 本机**无 git 客户端**（PATH 与 Program Files 均无 `git.exe`），`third_party/runmat` 为 vendored 目录、无 `.git`，
  因此**没有提交级证据**，只有文件系统 mtime 与内容哈希。
- mtime 可被任何写操作刷新（含格式化工具、编辑器保存、`touch` 类操作），因此「窗口内出现过」**不等于**「内容有实质变化」；
  反之「窗口内没出现」也**不等于**「期间从未被改过」（可能改了又改回，或改后 mtime 被外部改回）。
- 本文件**不作任何「因此只有 N 个文件被改」的结论**，也不用于替代 diff。

## 1. 扫描分母

| 项 | 值 |
|---|---|
| 扫描根 | `F:\软件开发\TensorLab\third_party\runmat` |
| 文件类型 | `*.rs`（递归，含所有子 crate 与 `target` 外目录） |
| 全树 `*.rs` 文件总数（分母） | **3,272** |

## 2. 主窗口 `mtime ∈ (19:58:23, 21:04:35]` —— 命中 **2** 个

| # | 相对路径 | mtime | bytes | sha256 |
|---|---|---|---|---|
| 1 | `runmat-runtime\src\builtins\math\optim\fminunc.rs` | 2026-12-08 20:10:47 | 62,555 | `A2AF3C0C94F1AB6F75894DD2B54A32E6CB45889158327A873B6090D9438F78EF` |
| 2 | `runmat-runtime\src\builtins\math\optim\common.rs` | 2026-12-08 20:16:49 | 31,086 | `3701185FBFA3469EC3A33F52517EED7AC8DE46D628A9E42577A39A0367022C05` |

边界核对（实测，防止闭开区间写错）：窗口中**没有任何** .rs 的 mtime 恰为 19:58:23 或恰为 21:04:35
（在 19:58:21–19:58:25 与 21:04:33–21:04:37 两段内查询，返回空）。故区间开闭选择不影响本窗口命中结果。

## 3. 扩窗对照 `mtime ∈ (19:58:23, 21:25:00]` —— 命中 **3** 个

列出扩窗，是为了让 `optimset.rs` 不因我 21:15:10 的再次写入而**机械地掉出主窗口**却不出现在任何清单里。仅列事实：

| # | 相对路径 | mtime | bytes | sha256 | 与主窗口关系 |
|---|---|---|---|---|---|
| 1 | `runmat-runtime\src\builtins\math\optim\fminunc.rs` | 20:10:47 | 62,555 | `A2AF3C0C…438F78EF` | 主窗口内 |
| 2 | `runmat-runtime\src\builtins\math\optim\common.rs` | 20:16:49 | 31,086 | `3701185F…7022C05` | 主窗口内 |
| 3 | `runmat-runtime\src\builtins\math\optim\optimset.rs` | **21:15:10** | 24,747 | `2F5F8C0C…4AF95D` | **主窗口外**（晚于 21:04:35） |

## 4. 需要登记的两条机械事实（不是结论）

1. `optimset.rs` 当前 mtime 为 **21:15:10**、24,747 B / `2F5F8C0C…4AF95D`，即 B1 单前缀修复后的版本；
   该版本**晚于**主窗口上界 21:04:35，故不落入 §2。
2. `optimset.rs` 在 21:15:10 之前的那一版，按**同期文档记录**为 24,739 B / mtime 20:09:37 / `7BFADEE2…FC494B`
   （V2 第一版 exe `C8D4F622` 所含版本；记录出处 `2026-12-08-optimset-v2-build-receipt.md` §3 第 29 行，
   该文件 mtime 21:15:35 早于后续改动）。分层写清：
   - **记录可核**：上述三元组在同期文档里可查，与今日说法一致；
   - **版本不可复现**：该 24,739 B 内容已被 21:15:10 的 24,747 B 版本覆盖，磁盘无副本，无法重算或逐行比对。
   这属于「mtime 扫描无法回溯被覆盖历史」的一例。
3. 以上各条只陈述文件系统与既有记录的事实，**不据此推断「改过哪些文件」的完整集合**。

## 5. 复现命令（任何人可原样重跑）

```powershell
$root='F:\软件开发\TensorLab\third_party\runmat'
$lo=[datetime]'2026-12-08 19:58:23'; $hi=[datetime]'2026-12-08 21:04:35'
$all=Get-ChildItem -LiteralPath $root -Recurse -Filter *.rs -File -ErrorAction SilentlyContinue
"TOTAL_RS=$($all.Count)"
$all | Where-Object { $_.LastWriteTime -gt $lo -and $_.LastWriteTime -le $hi } | Sort-Object LastWriteTime | ForEach-Object {
  $rel=$_.FullName.Substring($root.Length+1)
  "{0}`t{1:yyyy-MM-dd HH:mm:ss}`t{2}`t{3}" -f $rel,$_.LastWriteTime,$_.Length,(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash
}
```

## 6. 交接口径

- 本清单及其分母（3,272）由我采集，**我只交清单、出结论的人不是我**。
- **结论已由 Leader 于 2026-12-08 21:43 下**：他**独立扫描、未以本清单为前提**，给出闭合论证（窗口内被改过的 `.rs`
  只有两种命运：之后没改 ⇒ 现存 mtime 落在窗口内必在 `WIN_HIT`；之后又改 ⇒ 现存 mtime > 21:04:35 必在 `POST_BUILD`），
  据此得「⊆ {`common.rs`, `fminunc.rs`, `optimset.rs`}，恰好三文件」。
  **完整引用（含扫描时间、分母 3,272、两个集合原文、两条前提）写在
  `2026-12-08-optimset-v2-acceptance-report.md` §3.2–§3.4，禁止压缩成「已核实只有三文件」。**
- 该论证的两条前提：① **mtime 可被刻意保留/重置**（复制保时、手工 touch），无 git 无法排除
  ⇒ 前提是「期间没人刻意伪造 mtime」；② `POST_BUILD` 只覆盖到 **21:42:57**，此后如有改动需重跑。
- 本文件 §3 的「扩窗对照」**只作交叉核对，不作主证据**（闭合论证已覆盖「被再次修改」情形）。
