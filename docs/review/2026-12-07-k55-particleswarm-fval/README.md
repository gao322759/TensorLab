# K55 证据冻结目录

正文在上一级：`docs/review/2026-12-07-k55-particleswarm-fval.md`。
本目录只放**原始实测产物**（按原字节复制，`utimes` 保留源 mtime），不放结论。

## 目录内容

| 子目录 | 内容 | 来源 |
|---|---|---|
| `raw_final/` | 4 组高精度探针（`f1..f4`）的 `.m` 源码 + 每组 3 跑日志 + 汇总 `final_evidence.txt` | `target/k55/final/` |
| `raw_matrix/` | 6 个 case（A–F）的 `.m` 源码 + 各 3 跑日志 + 汇总 `matrix.txt`，含被测副本 `psw_copy.m` 与外部目标 `k55obj.m` | `target/k55/matrix/` |
| `raw_driver/` | 产生上述结果的驱动脚本 `final.cjs`、静态核对脚本 `static_cmp.cjs` | `target/k55/final.cjs`、`target/k55/static_cmp.cjs` |
| `TRIPLETS.md` | **自动生成**的三元组表（bytes / LF / endsLF / lines(口径B) / CRLF / sha256 全 64 位 / 源 mtime） | `freeze_evidence.cjs` |
| `freeze_evidence.cjs` | 冻结与核验脚本（`--check` 只比对不复制） | 本目录 |

## 为什么三元组单独成表，而不是插进每个原始日志的文件头

原始日志是**机器输出的转录**。往文件头插字会改字节，`sha256` 就不再是证据指纹——那份 15,262 B / `630105EF2DE4066F029EDD05A3FEECFF9C1C83F432BA4CBA46C9B3FF83D23CD5` 的原文也就不可追溯了。
所以：**原始件保持字节不变，三元组单独成表**。要核验就重跑 `--check`，它逐条比对 bytes / lines(口径B) / sha256。

## 复算

```
cd F:/软件开发/TensorLab
node docs/review/2026-12-07-k55-particleswarm-fval/freeze_evidence.cjs --check
```

全 MATCH 退出码 0；任何一条不符打印 `MISMATCH`（附实测值与表内值）并 exit 1。

## 行数口径（务必按这个算）

`lines(口径B) = LF(0x0A 的个数) + (末字节不是 0x0A 时为 1，否则为 0)`，等价 .NET `ReadAllLines`。
旧写法「数 `0x0A` 再 +1」只在文件**不以换行结尾**时才与它相等；本目录 `final_evidence.txt` 就是反例：`LF=474`、末字节 `0x0A` ⇒ 口径B=**474**（按 `\n` 切分得 475）。正文 §0.1 已登记这条勘误。

## 不许从这里得出的结论

1. `raw_matrix/` 里的 `0.9998` / `0.5000` 是 `disp` 的 **4 位显示值**，**不得**作为 `%.17g` 级证据。
2. 本目录不含任何「函数已通过校验」的含义：`optimization.json` 里 `particleswarm` 是 `matlab:false`，复跑时整函数判 SKIP ⇒ **未测**。
3. 「真名 vs 改名副本行为不同」「真名 + 外部文件句柄报 `Not enough input arguments.`」这两条只是观测事实，归因在 L3/L5 的另单，**不在本单结论内**。

## 原件位置

`target/k55/final/`、`target/k55/matrix/`、`target/k55/final.cjs`、`target/k55/static_cmp.cjs` —— **字节未动**，各目录内 `SUPERSEDED-BY.txt` 指向本目录。`target\` 会被 `cargo clean` 扫掉，所以权威副本在本目录。
