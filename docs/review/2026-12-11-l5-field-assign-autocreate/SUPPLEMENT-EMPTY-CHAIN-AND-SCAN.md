# 补证：动态空值链五件真值 + `#[cfg(test)]` 命中清单 + 单点自检脚本基线

归属 `TL-L5-FIELD-ASSIGN-AUTOCREATE-R2`（runtime-lead / L3–L5）。本文件是对 `TRUTH-AND-LAYERING.md` 与 `PATCH-PLAN-R2.md` 的两点补充，不修改已冻结的两份文件的 sha。

## §1 动态空值链的五件真值（本单「空值规则」那一半的动态侧）

真值来源：MATLAB `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`，脚本 `F:\tl_tmp\fields\df3.m`（632 B），采集时刻 2026-12-11 08:52（本机 `zh_CN`，GBK 控制台，输出按 UTF-8 显式解码，无 BOM）。
捕获：`raw\df3_ml.out.bin` 246 B / `e7afce6d9e11ca88c737f207ce2edc37d09dd42797e79a417ce69377755cb404`；`raw\df3_ml.err.bin` 0 B（sha256 `e3b0c442…b7852b855` = 空文件标准值）；exit=0，耗时 9.7 s。

| 格 | 脚本 | 前值（成对必给） | 后值 class / size / numel / isfield / fieldnames |
|---|---|---|---|
| D3 | `x=zeros(0,3); f='c'; x.(f)=1` | `class=double size=[0  3] numel=0` | `struct` / `[1  1]` / `1` / `isfield=1` / `fields=[c]`，`x.(f)=1` |
| D4 | `y=zeros(0,0); g='d'; y.(g)=2` | `class=double size=[0  0] numel=0` | `struct` / `[1  1]` / `1` / `isfield=1` / `fields=[d]`，`y.(g)=2` |

已冻结捕获 `raw\df1_ml.out.bin`（364 B / `5e8a1ec9…9d648d`）里的动态格，与上表同源互相印证：

- `D1`  `x=[]; f='a'; x.(f)=1` —— 前 `class=double size=[0  0] numel=0`；后 `class=struct size=[1  1] numel=1 isfield=1 fields=[a] val=1`（五件齐）。
- `D2`  `y=0; g='a'` 风格的非空动态格 —— `id=[MATLAB:structAssToNonStruct]`，msg 与静态链同串。
- `D3'` `zeros(0,3)` 动态 —— `struct [1  1] numel=1 fields=[c]`（该次捕获未取 `isfield`，本文件 §1 表已补全）。

结论（动态链）：空值（`numel==0`）经**动态字段名**写字段同样建 struct，五件（class/size/numel/isfield/fieldnames）与静态链 X1/X2 一致；非空则报 `MATLAB:structAssToNonStruct`。故 `:529` 的谓词必须是 `allow_init && numel()==0`，不能按「静态/动态」分叉。

## §1b 空值两链「改前 / 改后」实测表（改后须在 r14 新 exe 上补）

同一脚本 `F:\tl_tmp\fields\df3_tl.m`（834 B）分别在 TL 旧锚与（将来的）新 exe 上跑，脚本本身不含任何预期，只打印实测。

改前所用的 exe：r12 冻结锚 `docs\review\2026-12-11-l2-l7-lastwarn-wire\exe-frozen\tensorlab-B68AA427.exe` —— **180,812,800 B / `b68aa42703101936808949e2143d5d64b30746312ed30d7edce4b5427c1ec08a` / mtime 2026-12-11 06:35:48.521**。
改前捕获（2026-12-11 08:57，exit=0，0.8 s，stderr 仅 `[VM 63.0 ms]`）：`raw\df3_r12_tl.out.bin` **226 B / `889e300f1ad467c3be29b70ef01897252caf772d48dac3af74168cea6a71a86b`**；`raw\df3_r12_tl.err.bin` 13 B / `182ab271116ab52d15740ac25848b83b63177d8650d4fca3f0dda5bfa69c3880`。

| 格 | 脚本 | 前值（成对） | 真 MATLAB 后值（§1） | TL 改前（r12 `B68AA427`） | TL 改后（r14，待补） |
|---|---|---|---|---|---|
| D3 | `x=zeros(0,3); f='c'; x.(f)=1` | `double size=[0  3] numel=0` | `struct [1  1] numel=1 isfield=1 fields=[c] val=1` | **报错**：`id=[RunMat:StoreMember]` / `msg=[StoreMember on non-object]`，赋值未发生 | 待 r14 |
| D4 | `y=zeros(0,0); g='d'; y.(g)=2` | `double size=[0  0] numel=0` | `struct [1  1] numel=1 isfield=1 fields=[d] val=2` | **报错**：同上 `RunMat:StoreMember` / `StoreMember on non-object` | 待 r14 |

读法：TL 改前两格都停在 `:556 _ =>` 的英文兜底（`zeros(0,N)` 是 tensor 形态、`numel==0`），说明现行 `:529` 只认 `Value::Num(0.0)` 这一种「空」，其余空值形态一律走到报错臂 ⇒ 这是本单「该成功处报错」方向的第 3、第 4 个实测格（前两格为 T2 静态 `x=0`、动态 `y=0`）。改后两格必须与中列逐字一致（`class/size/numel/isfield/fieldnames/val` 六项），并在表内填新 exe 的 bytes+sha256 与捕获指纹；未落地前本表**不得**被读成「已对齐」。

## §2 `src\` 内嵌 `#[cfg(test)] mod tests` 的命中清单（可复核）

扫描口径（与 `CHECK-MSG-SINGLE-POINT.ps1` 完全一致）：根 `third_party\runmat`，全部 `*.rs`，排除路径含 `\tests\`、`\examples\`，只保留含 `\src\`。

- `SCANNED_FILES = 2846`（生产 `src` 下 `.rs` 文件数，分母非 0）。
- 锚串 = `不支持使用点进行索引`（10 个 CJK 码点，单行必现连续子串，class 名插值发生在其之前，不破坏连续性）。
- **修补前基线（2026-12-11 08:52:29）`ACTUAL_N = 0`** —— 模板此刻尚未写入任何 `.rs`，因此**内嵌 `#[cfg(test)]` 命中清单为空：无（empty）**。
- 同一扫描中 `structAssToNonStruct` 亦 0 命中 ⇒ 目标 identifier 是本单新增，不是既有常量改名。

**「空」是怎么判出来的（表达式逐条列出，不用一句「无」了事）**
- 扫描器：`probes\CHECK-MSG-SINGLE-POINT.ps1`（现行 2467 B / `625ec0ce…937278`）。
- 锚串（由码点构造，避免 `.ps1` ANSI 读取问题）：`-join ([char]0x4E0D,[char]0x652F,[char]0x6301,[char]0x4F7F,[char]0x7528,[char]0x70B9,[char]0x8FDB,[char]0x884C,[char]0x7D22,[char]0x5F15)`。
- 目录过滤：`[IO.Directory]::EnumerateFiles($Root,'*.rs',AllDirectories)` → 排除 `(^|\\)tests\\`、`(^|\\)examples\\` → 保留 `(^|\\)src\\` ⇒ `SCANNED_FILES=2846`。
- 行判定：逐行 `[IO.File]::ReadLines()` + `$line.Contains($anchor)` ⇒ `ACTUAL_N=0`；命中行还须 `Contains(-join([char]0x7684,[char]0x53D8,[char]0x91CF))`（尾 `的变量`）否则 ABORT。
- 因此**内嵌 `#[cfg(test)] mod tests` 的命中清单：空（empty）**；因为全量 0 命中，本轮不存在「命中落测试区需人工判定」的条目。该 0 由 §3b 的 PC1（`ACTUAL_N=1`，同一表达式）背书，不是「未证明能找东西的 0」。
- 若将来命中非 0：逐条列 `file:line`，并对落在 `#[cfg(test)] mod tests` 内的行单独标注「不计生产分母」，附该模块起止行号。

修补后必须在同一脚本上重跑：`ACTUAL_N` 由 0 → 1，且命中行若落在 `#[cfg(test)] mod tests` 区，则逐条列 `file:line` 并说明「不计生产分母」的理由。若 `ACTUAL_N ≠ 1` 一律 FAIL/ABORT（0 单独提示「模板可能被跨行拆分」）。

## §3 单点自检脚本与基线（门不恒真的证明）

`probes\CHECK-MSG-SINGLE-POINT.ps1` 现行版本（含阳性对照修正）**2467 B / LF 59 / CR 0 / nonascii=0 / `625ec0ce1a1cf41f11254ce0f20475a7a15daad15a52a6fb54a1c40cbe937278` / mtime 2026-12-11 08:54:12.715**；修正前的首版为 2455 B / `389b0bbd6d9e23b86b8f119b54637998f9816268f50d66fa652413bca289ba4a`（mtime 08:51:29.179），差异见 §3b。全 ASCII（PS 5.1 按 ANSI 读 `.ps1`，锚串与项目路径均由码点构造，避免 mojibake）。

断言：`SCANNED_FILES > 0`（否则 ABORT，不把「分母空」当唯一）、`EXPECT_N`、`ACTUAL_N`、命中行须同时含模板尾 `的变量`（否则 ABORT `TEMPLATE_MAY_BE_SPLIT_ACROSS_LINES`）。

修补前实跑（08:52:29 / 08:52:37）：

```
-ExpectN 0 -> SCANNED_FILES=2846 EXPECT_N=0 ACTUAL_N=0  PASS  exit=0
-ExpectN 1 -> SCANNED_FILES=2846 EXPECT_N=1 ACTUAL_N=0  FAIL  exit=1
```

第二格 exit=1 说明该门在当前树上**不恒真**（不是永远 PASS 的摆设）；修补后必须为 `ACTUAL_N=1` 且 exit=0。

## §3b 阳性对照：证明这个脚本「能扫到东西」（`ACTUAL_N=0` 才有意义）

只用 `-ExpectN 0/1` 打真实树，只证明「它会比 EXPECT 与 ACTUAL」；`ACTUAL_N=0` 本身不能证明扫描逻辑能命中。故用 `-Root` 指向 `F:\tl_tmp\` 下的假树（路径形状 `<root>\src\*.rs`，与生产过滤口径同形）做四格对照：

| 格 | 假树 | 内容 | 期望 | 实测（2026-12-11 08:54:20–31） |
|---|---|---|---|---|
| PC1 | `F:\tl_tmp\pcs\pos` | 1 个含完整模板的单行（锚串 + 尾 `的变量`） | PASS exit 0，`ACTUAL_N=1` | `SCANNED_FILES=1 EXPECT_N=1 ACTUAL_N=1 HIT=src\fake_pos.rs:4` **PASS exit=0** |
| PC2 | 同上 | 同一棵树，`-ExpectN 0` | FAIL exit 1（真的在数） | `ACTUAL_N=1` **FAIL exit=1** |
| PC3 | `F:\tl_tmp\pcs\neg` | 1 个不含锚串的文件 | PASS exit 0，`ACTUAL_N=0` | `SCANNED_FILES=1 ACTUAL_N=0` **PASS exit=0** |
| PC4 | `F:\tl_tmp\pcs\notail` | 锚串存在但同行无尾 `的变量`（模板被拆行的形态） | ABORT exit 2 | `ACTUAL_N=1` + `TAIL_MISSING=src\fake_notail.rs:5` **ABORT TEMPLATE_MAY_BE_SPLIT_ACROSS_LINES exit=2** |

假树指纹：`fake_pos.rs` 335 B / `66f38f2054ace1917e274ca5f14ee74d555bc54a7482f42ce330c2be1fcc1043`；`fake_neg.rs` 150 B / `6ca964786f9443e8aa7b49817a667e9fdcddc91390e8c55e5c97ceda22502805`；`fake_notail.rs` 252 B / `b88713461780d245f0113665937746bda13c885c2e2d6049d97745bed2136d55`（三者 mtime 08:53:43 / 08:53:45 / 08:53:48）。

**阳性对照抓出的真 bug（修正已落地）**：首版三行过滤写的是 `if($rel -match '\\tests\\')` / `'\\examples\\'` / `if($rel -notmatch '\\src\\')`，其中 `-notmatch '\\src\\'` 要求 `src` 前必须有一个反斜杠，而**根级** `src` 的相对路径形如 `src\fake_pos.rs`（前面没有反斜杠）⇒ 整棵树被过滤成 `SCANNED_FILES=0`，PC1 直接 `ABORT ABORT SCANNED_FILES=0`。修正为 `(^|\\)tests\\`、`(^|\\)examples\\`、`(^|\\)src\\` 后 PC1 才得到 `SCANNED_FILES=1 / ACTUAL_N=1`。这正是「未证明能找东西的 0」的实例：若没有假树，真实树上的 `SCANNED_FILES=2846` 只是恰好因为生产路径都带 `runmat-xxx\src\` 而侥幸成立，根级 `src` 的单 crate 布局会静默扫 0。

修正后真实树复跑（08:54:47 / 08:54:55）：`SCANNED_FILES=2846 EXPECT_N=0 ACTUAL_N=0 PASS exit=0`、`SCANNED_FILES=2846 EXPECT_N=1 ACTUAL_N=0 FAIL exit=1` —— 分母与命中数未被修正改变，仍在「不恒真」状态，等 Step A 落地后必须变 `ACTUAL_N=1 / exit=0`。



**首版作废（一句话落档）**：首版 `probes\CHECK-MSG-SINGLE-POINT.ps1` 2455 B / `389b0bbd6d9e23b86b8f119b54637998f9816268f50d66fa652413bca289ba4a`（mtime 08:51:29.179）作废，原因是过滤写成 `-notmatch '\\src\\'`，强求 `src` 前必须有一个反斜杠，在**单 crate 根级 `src` 布局**下把整棵树过成 `SCANNED_FILES=0` 并静默给出「0 命中」——正是「`0 命中 ≠ 不存在`」的教科书实例（坑 115 同族）。

**成立前提（写清，禁止外推）**：真实树 `SCANNED_FILES=2846` 成立的前提是 runmat 的全部生产路径都形如 `runmat-xxx\src\...`；**根级 `src` 不在本仓库的生产形态内**。把这份脚本用到别的仓库（如 TensorLab 自己的 `crates\tl-*`）之前，必须先用该仓库的阳性样本复跑 PC1，否则会再次静默扫 0。

## §4 扫描域边界（如实标注，别当成「全仓唯一」）

本 grep 只覆盖 `third_party\runmat\**\src`。TensorLab 自己的 crate（`crates\tl-*`）若将来出现同一句中文断言，本检查**不会**拦截。本单只声明「runmat 生产源码内该 message 只有一个生成点」，不声明「全仓唯一」。
