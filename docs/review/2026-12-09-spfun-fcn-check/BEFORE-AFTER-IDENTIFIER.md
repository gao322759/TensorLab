# spfun 修前 / 修后 identifier + message 对照（唯一验收证据）

执行者：toolbox-lead｜时间：2026-12-09 22:02｜被测 exe：`target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe`（180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`）

**为什么需要本文件**：`toolbox_compare` 的 detail 列**只记 message、不记 identifier**，所以 `spfun-abnormal-7` 修前修后 detail 逐字相同；identifier 的变化只有在 m 内 `catch` 里才能看到。本文件即该变化的直接取证。

---

## §1 修前状态的取回（先说清它从哪来）

`git show HEAD:toolbox/ml_sparfun_spfun/spfun.m` **失败**——原文错误：
```
fatal: path 'toolbox/ml_sparfun_spfun/spfun.m' exists on disk, but not in 'HEAD'
```
⇒ 该文件是**未纳入版本控制的新文件**（`git status --porcelain` 里属 untracked），**git 里没有修前版本**。

修前状态靠**按原读取内容重建 + sha 校验**恢复：
- 重建件 `.tmp\spfun_before\spfun.m` = **889 B / LF 27 / CR 0 / `0A6F868E18B685A1C2267AF50E2E3F971A0E352C166A5E86716405D236396C7A`**
- 与 21:35 改动前采集的清单值 **逐字段相等（889 B / 同 sha）** ⇒ 重建件即修前原件，可用于复现。
- **判据**：只有 sha 相等才允许当修前状态用；不相等就必须停下（本次相等）。

**方法教训（已记）**：本次是「差一点永久丢失修前状态」——清单只记 sha 不记内容，且文件未入版本控制。以后改文件前，除 sha 清单外**必须保证内容可回取**（已入库，或落副本）。

### §1.1 补：入库状态**不能按目录/按批推定**（Leader 22:08 指出，我复算一致）

| 事实 | 复算命令 | 我的复算结果 |
|---|---|---|
| `toolbox/ml_sparfun_spfun/spfun.m` | `git ls-files --error-unmatch <path>` | **EXIT=1**，`error: pathspec '...' did not match any file(s) known to git` ⇒ **UNTRACKED** |
| `toolbox/image/imnoise.m` | 同上 | **EXIT=0**，回显路径 ⇒ **TRACKED** |
| `toolbox` 盘上 `.m` 总数 | `Get-ChildItem -Recurse -Filter *.m -File` | **529** |
| 其中被 git 跟踪 | `git ls-files toolbox` 过滤 `\.m$` | **107** |
| ⇒ 未跟踪 | 相减 | **422** |

**纪律（升级后）**：改任何 m 文件**前**先对该文件单独跑 `git ls-files --error-unmatch <path>`：
- **TRACKED** ⇒ 可用 `git show HEAD:<path>` 取回修前内容（仍须核对 bytes/sha 与清单相等）；
- **UNTRACKED** ⇒ **必须**先落内容副本 + bytes/sha，git 救不了。

同批 `imnoise.m` 的可回取性已实证：`git show HEAD:toolbox/image/imnoise.m` 与改前备份 `raw\imnoise.m.before-batchA` **逐字节相等**——两者均 **1,226 B / LF 48 / CR 0 / `45C6E4D3D841DF67DE28F731348A41795F3357D196AD646DF5CC9A7E88A7F17C`** ⇒ 该文件修前状态有「git HEAD + 本地副本」双份可回取。

### §1.2 补：从 git 抽内容**必须用 cmd 重定向**，别用 `Set-Content -NoNewline`

我先用 `& git … show HEAD:… | Set-Content -NoNewline` 抽上面那个文件，得到 **1,181 B / LF 0 / CR 0 / `76FDC9C4BB8A86C9878EEF0F73944CA023A7A32B7CE532CC47FEF69704446B73`**——**这是伪件**：PowerShell 把多行数组交给 `-NoNewline` 时**丢掉所有换行**，把 48 行拼成一行。改用 `cmd /c "… show HEAD:… > out"` 后才是真件（1,226 B / LF 48 / 与备份相等）。

⇒ 若拿那个 1,181 B 的伪件去比对，会得出「HEAD 版与改前不同」的**错误结论**。凡声称「git 版本 = 某 sha」，必须用字节保真的重定向，且**必须把 LF/CR 一起报**（LF=0 本身就是伪件的自曝）。

## §2 七格对照（同 exe、同脚本、只换 `spfun.m`）

修前流：`.tmp\streams\spfun_before_cells.stdout.txt` 569 B / LF 20 / CR 0 / `CC01A709E9ABB905F72E8F9A7BB21EB1FD5BEEF684BD35DDD9F5FBEB50FFB882`
修后流：`.tmp\streams\spfun_after_cells.stdout.txt` 751 B / LF 20 / CR 0 / `9A343F182179BC6618D5A587382EF319C347F04F24B4BFEED7B92B2FB075D3C3`

| 格 | 调用 | 修前 identifier | 修后 identifier | 修前 message | 修后 message | 是否变 |
|---|---|---|---|---|---|---|
| U3 | `spfun('sqrt')` | `RunMat:NotEnoughInputs` | **`MATLAB:minrhs`** | `Not enough input arguments.` | `Not enough input arguments.` | **identifier 变；message 同** |
| U1a | `spfun(1,'abc')` | `MATLAB:math:mustBeFloat` | **`MATLAB:feval:argMustBeStringOrHandle`** | `Invalid data type. Argument must be double or single.` | `First argument must be a function handle or a character vector naming a function.` | **两者都变** |
| U1b | `spfun(1,sparse([4 0;0 9]))` | `RunMat:IndexOutOfBounds` | **`MATLAB:feval:argMustBeStringOrHandle`** | `Index out of bounds` | `First argument must be a function handle or a character vector naming a function.` | **两者都变** |
| U1c | `spfun(@sqrt,'abc')` | `MATLAB:math:mustBeFloat` | `MATLAB:math:mustBeFloat` | `Invalid data type. Argument must be double or single.` | 同左 | **不变（已正确）** |
| U1d | `spfun(@sqrt,sparse([4 0;0 9]))` | `NOERR` | `NOERR` | 值 `[2 0;0 3]` nnz=2 | 值 `[2 0;0 3]` nnz=2 | **不变（回归锚点）** |
| U2 | `spfun('sqrt',sparse([4 0;0 9]))` | `RunMat:IndexOutOfBounds` | `NOERR` | `Index out of bounds` | 值 `[2 0;0 3]` nnz=2 | **从误报错变为正确接受 char** |
| A6 | `spfun(1,sparse(2,2))`（用例 556） | **`NOERR`（静默成功，val `[0 0;0 0]` nnz=0）** | **`MATLAB:feval:argMustBeStringOrHandle`** | — | `First argument must be a function handle or a character vector naming a function.` | **从静默成功变为报错** |

## §3 三点必须写明的判读

1. **U3 的修前 id `RunMat:NotEnoughInputs` 不是 `narginchk` 产生的**：修前 `spfun.m` 里**没有任何元数检查**，该 id 来自**框架对函数调用的自动少参拦截**（message 同为「Not enough input arguments.」）。`narginchk` 自己的 id（`RunMat:NotEnoughInputs`，与框架同串但来源不同）由 `.tmp\spfun_p3\arity_probe.m` 单独实测，见 `RESULT.md` §2 A1。两件事不要混写。
2. **U2 的变化最容易被误读为「放宽」**：修前 char 作 fcn 会走进 `fcn(A(i,j))` 被当索引 ⇒ `RunMat:IndexOutOfBounds`；修后经 `str2func` 归一化 ⇒ 正常返回。MATLAB 同格是 `NOERR [2 0;0 3] nnz=2`，故这是**对齐**，不是放水。
3. **A6 才是本单的原始缺陷**：修前全零 S 使循环体一次不进 ⇒ fcn 从未被调用 ⇒ 非法 fcn 静默通过。修后校验前移到循环之前 ⇒ 必报。

## §4 附件三元组

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `.tmp\spfun_before\spfun.m`（重建的修前原件） | 889 | `0A6F868E18B685A1C2267AF50E2E3F971A0E352C166A5E86716405D236396C7A` | 27 | 0 |
| `.tmp\spfun_before\drv.m`（修前驱动） | 1,498 | `27505C084930651818969CB8C7CAF88D60AA0D9473A8FCB58A3305FC8EAC37C6` | 61 | 0 |
| `.tmp\streams\spfun_before_cells.stdout.txt` | 569 | `CC01A709E9ABB905F72E8F9A7BB21EB1FD5BEEF684BD35DDD9F5FBEB50FFB882` | 20 | 0 |
| `.tmp\streams\spfun_before_cells.stderr.txt` | 14 | `B99938F0FD9D5B88E7072AB63FB5A66D2150812CB564862E5539D388B14AF1F9` | 1 | 0 |
| `.tmp\streams\spfun_before_cells.exit.txt` | 2 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 1 | 0 |
| `.tmp\spfun_verify\drv_after.m`（修后驱动，同七格） | 1,457 | `D08DB11B13B31155F29EE13157A070A244A30DB849BD68B293417E7248A19ACB` | 60 | 0 |
| `.tmp\streams\spfun_after_cells.stdout.txt` | 751 | `9A343F182179BC6618D5A587382EF319C347F04F24B4BFEED7B92B2FB075D3C3` | 20 | 0 |
| `.tmp\streams\spfun_after_cells.stderr.txt` | 14 | `79044A6C823C2B3C8D83E01AF2B1BC36101A17BEE9C995B9A0DE78F2D4DA8126` | 1 | 0 |
| `.tmp\streams\spfun_after_cells.exit.txt` | 2 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 1 | 0 |

两次运行的 `exit` 均为 `0\n`（同 sha），stderr 均 14 B 的 `[VM … ms]` 前缀。
