# 草稿：identifier 口径差 2 条（供 platform 编号，不由本单写入 gaps.md / kernel-notes.md）

- 来源任务：`TL-L7-ELFUN-DISCRIM-POWER-CERT`（toolbox-lead）
- 起草时点：2026-12-09 04:22（+08:00）
- 交付对象：platform-eng-lead（共享文档独占持笔，本文件只是**待编号草稿**，未改任何共享文档）
- 定性：**两侧都报错**，仅 `identifier` 字符串不同 ⇒ 判"一致"，不构成行为缺陷；登记目的是让"缺参 identifier 族"有可引用的编号，避免后续每单重复讨论。
- 证据锚：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`（180,750,848 B / mtime 2026-12-08T14:06:05.312Z / `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`），raw：`probes\ML_CERT6.txt`、`probes\TL_CERT6.txt`、`probes\ML_ARITY.txt`、`probes\TL_ARITY.txt`

## 条目 1：缺参调用的 identifier —— `MATLAB:minrhs` vs `RunMat:NotEnoughInputs`

| 项 | 内容 |
|---|---|
| 触发用例 | `nthroot(8)`（elfun.json 中 `nthroot` 的 `abnormal` 第 2 条）、`nthroot([8 27])` |
| R2026a | `ERR`，identifier = `MATLAB:minrhs` |
| TL（本锚 exe） | `ERR`，identifier = `RunMat:NotEnoughInputs` |
| 一致点 | 都抛错、都不返回数值；`maxrhs` 侧两侧**同名**（`nthroot(8,3,1)` 两侧均 `MATLAB:TooManyInputs` / `RunMat:TooManyInputs`） |
| 差异点 | 仅"缺参"方向 identifier 前缀与助记符不同（`minrhs` 为 MATLAB 的通用少数实参族） |
| 建议分类 | 既有 identifier 口径差（与 elfun-1 已裁定的 locale/运行时差同族）；**不判 FAIL** |
| 关联在办 | `TL-L5-ARGC-IDENTIFIER-FAMILY`（参数个数族 identifier 盘点，当前 blocked）——本条目可作为该单的实测样本之一 |

## 条目 2：`cplxpair('x')` 的 identifier —— `MATLAB:eps:invalidClassName` vs `MATLAB:cplxpair:mustBeFloat`

| 项 | 内容 |
|---|---|
| 触发用例 | `cplxpair('x')`（elfun.json 中 `cplxpair` 的 `abnormal` 第 2 条） |
| R2026a | `ERR`，identifier = `MATLAB:eps:invalidClassName` |
| TL（本锚 exe） | `ERR`，identifier = `MATLAB:cplxpair:mustBeFloat` |
| 一致点 | 都抛错，且都在做"输入必须是浮点"的校验 |
| 差异点 | 报错**位置**不同：R2026a 在校验路径上先撞 `eps` 的类名校验（`eps('x')` 报 `invalidClassName`）才报错；TL 直接由 `cplxpair` 自身的类型守卫报 `mustBeFloat` |
| 建议分类 | identifier 口径差（同族第 2 例）；**不判 FAIL** |
| 备注 | 该差异**不**意味着 TL 少做了校验——两侧都不接受 `char` 输入；若将来要"逐字对齐 identifier"，需在 `cplxpair` 内改为先走 `eps` 类名检查或换 identifier，属实现侧选择，本单不主张改 |

## 编号建议（留给 platform）

- 两条可以并成一条"参数/类型校验 identifier 口径差（elfun 族）"，也可以拆两条；请按 gaps.md 现有编号段落的粒度决定。
- 引用时请带上"两侧都报错、判一致"这半句，避免被后来者读成"TL 少校验"。
