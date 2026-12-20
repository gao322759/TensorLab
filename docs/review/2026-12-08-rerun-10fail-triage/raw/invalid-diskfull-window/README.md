# 为什么这两份 tsv 留在这里（不要删）

## 这两份是什么

| 文件 | 与现役同名表的关系 |
|---|---|
| `ruler-mutation-verdicts.INVALID-diskfull-window.tsv`（4,338 B / `D49BCED1AAAA0D3C337CBE3D2910E8DABDD83830343B92F201784569A9B8826A`） | 与 `..\ruler-mutation-verdicts.tsv` **逐字节相同** |
| `ruler-mutation-A-sweep-214records.INVALID-diskfull-window.tsv`（21,720 B / `F5D976FC944DAF8D3FEFCEB010CCEAEFAE9B4F89AD50721C2278298A98D2276C`） | 与 `..\ruler-mutation-A-sweep-214records.tsv` **逐字节相同** |

## 为什么改名搬进来

2026-12-08 23:53–2026-12-09 01:19 之间本机 `C:` 盘剩余 0 字节。我起初按「时间窗」规则认为窗口内落盘的产物可能被静默截断，于是把这两张表移入本目录留痕，并在磁盘恢复后**重采原始字节 + 重算**了这两张表。

01:23 Leader 更正口径：**风险按卷判，不按时间窗判**——这两张表写在 `F:\软件开发\TensorLab\…`（F: 全程 558 GB 空闲），本无截断风险。

## 为什么保留而不是删掉

1. 它们是「我确实按时间窗口径作废过、又重算过」的**物证**；删掉之后，"我们核过磁盘满没影响结果"就只剩下我的自述，无法复核。
2. 保留的成本是 26 KB；去掉的代价是一段无法验证的历史。
3. 任何人可用一条命令复核等价性：

```bat
cd /d F:\软件开发\TensorLab
node tools\analysis\triplet.cjs "docs\review\2026-12-08-rerun-10fail-triage\raw\ruler-mutation-verdicts.tsv"
node tools\analysis\triplet.cjs "docs\review\2026-12-08-rerun-10fail-triage\raw\invalid-diskfull-window\ruler-mutation-verdicts.INVALID-diskfull-window.tsv"
```

两条输出的 bytes 与 sha256 必须相同；扫描表同理。

## 生效版本

现役（被报告引用、被后续单复用的）是**上一级目录**里不带 `INVALID` 后缀的两份。本目录内文件**不得**作为任何结论的输入。
