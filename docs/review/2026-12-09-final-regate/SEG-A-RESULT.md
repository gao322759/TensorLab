# FINAL-REGATE 段 A 实测结果（2026-12-09，修订 r3）

- 产出人：platform-eng-lead（门禁/验收，非当事人）
- 依据：`RECHECK-LIST.md` §5.1 段 A 定义 —— 文件级 diff、树指纹、数值对拍、尺寸/类型/identifier、文件存在性；**不涉及输出文本/换行/间距的一律归段 A**
- 性质：**实测级（D6）**
- 前置：第 0 号前置 PASS（`target\artifacts\tensorlab-fmt3-B3569631-20261209-031823.exe` / **180,759,040 B** / `B356963109DF5F2197FFBF0AA12103B99364EB4079D6FB2A74987AD3E625A929`，与 `verify_fmt3_build.txt@03:19:17` 的 `EXE_SHA256` 逐位相同；r3 采 demo 前再次独立采得同值）

> **本段必须挂的一句（Leader 05:15 指定）**：`demos\signal_toolbox.m` 自 2026-12-07 起 `run` 退出 1，**与本段结论无关**，但「**demo 全绿**」不成立。
> **r3 更新**：该 demo 已于 `2026-12-09 05:28:03.998` 由 L7 层修复，`run` 现退出 0（§A1.7）。**「自 12-07 起 10 个 demo 中 1 个红」这段历史事实不变**；「当前 demo 全绿」在 TL 侧成立（10/10 EXIT=0），**在 MATLAB 侧仍不成立**（§A1.8）。

> **r3 修订摘要（Leader 05:32 四条裁决）**：① §A1.1 拆成**两句独立成立**的话（枚举完整 ↔ 口径窄）；② §A4 fmt 改判为「存量债·单独立单·不进本轮判据」，并记 `adversarial.rs` 合流风险；③ 新增 §A5「已取证·待裁」，**不拟 `TL-` 前缀、编号待裁决 ⑪**；④ 坑 74 已按 Leader 要求先核对与坑 71 是否同机理，结论「不同层」并互引（登记于 `docs\kernel-notes.md`）；⑤ 新增 §A1.3 最终树指纹、§A1.7 demo 独立复核、§A1.8 `stft` 签名新发现、§A6 窗口排布。

---

## §A1 树指纹 / 文件级 diff（**已完成**）

### A1.1 基线口径（Leader 05:32 裁决：必须拆成两句，不得合并）

- **①「956 = 全仓 `.m` 全集」**：按 `mtree_fingerprint.ps1` 的采集规则（`-Filter '*.m'` + 排除四项），当前枚举得 **956** 个 `.m`，与基线 `#meta files=956` 一致；双向差集 **NEW=0 / DELETED=0**（§A1.4）。**在该 scope 内枚举是完整的，没有漏项。**
- **②「scope 只有 `.m`」**：Rust 源码（`crates\`、`apps\`）、`tests\toolbox_cases\*.json` 等非 `.m` 文件**一律未覆盖**。本条与 ① 相互独立：① 说「枚举没漏」，② 说「口径本身窄」。**不得合并成「956 覆盖不全」**——那会让人误以为枚举漏了。

- **基线**：`docs\review\2026-12-09-format-compact-loose\mtree_T_FMT_post.tsv`（`at=2026-12-09 03:21:41` / `files=956` / `7DFD4BFFA4858905B8231A7D38FD911FBF8230F060D8A0D07E0ED5699440B5AC`）
- **生成器**：`docs\review\2026-12-09-format-compact-loose\mtree_fingerprint.ps1`（只读，未改动）。关键行：`:16` `-Filter '*.m'`；`:9`/`:14`/`:20` 排除四项（`StartsWith` 前缀）；`:33-35` 相对路径 + bytes + sha256；`:38-42` `manifest_digest_sha256`。
- **做法**：不做范围反推，直接对基线自己声明的 956 条路径逐条重采 `bytes` + `sha256` 比对，不因「范围猜错」制造假差。

### A1.2 快照一：**段 A 判定快照**（`2026-12-09 05:21:59.207`，demo 修改前）

| 项 | 数 |
|---|---|
| 基线文件数 | **956** |
| 逐字节一致（bytes + sha256 全同） | **954** |
| 缺失 | **0** |
| bytes 变化 | **2** |
| bytes 同但 sha 不同（静默改内容） | **0** |

耗时 3.5 s，`cargo/rustc` 进程 0。证据：`raw\SEG_A_TREE_DIFF.txt`（573 B / `04610D94022E2BE2B69D527A2143B69F78FC8CE3818259117F60A11BB84664ED`）。
2 个变化文件 = `toolbox\ml-elfun\secd.m`（469→958）、`sech.m`（468→1,669），**全部归属 `TL-P0-ELFUN-3`**，且「改前」值与 `TREE_ELFUN3_PRE`、「改后」值与 `TREE_ELFUN3` **逐位相同**：

| 记录 | 来源 | secd | sech |
|---|---|---|---|
| `mtree_T_FMT_post.tsv` | FORMAT 收尾树指纹（03:21:41） | 469 / `BC114DAD…` | 468 / `863155B4…` |
| `TREE_ELFUN3_PRE.txt` | elfun-3 改前树（该单自采） | 469 / `BC114DAD…` | 468 / `863155B4…` |
| `TREE_ELFUN3.txt` | elfun-3 改后树（该单自采） | 958 / `BB5162BD…` | 1,669 / `8919D403…` |
| **本段重采（05:21:59）** | 我，独立 | **958 / `BB5162BD…`** | **1,669 / `8919D403…`** |

> **此快照用途固定**：用于本次 verdict；**不得**当作最终树指纹，**不得**在其上追加后续变更。

### A1.3 快照二：**最终 `.m` 面指纹（05:32:56.893）**（demo 修复后；Leader 05:25 指令「两份分清」＋ 05:37 改名裁定）

demo 由 L7 层于 `2026-12-09 05:28:03.998` 修改完成（L 05:25 放行、我 05:27 通知可动）。耗时 **4.86 s**，范围与基线完全同口径。

> **改名与禁写（Leader 05:37 裁定）**：本快照原名「最终树指纹」，**名字作废**，现为「**最终 `.m` 面指纹（05:32:56.893）**」。
> 理由：`05:32:56.893` **落在 numeric 打补丁的时间窗内**（05:32 起跑），而生成器是 `-Filter '*.m'` ⇒ 本采样**对 Rust 侧正在发生的事完全无知**。
> **禁止**写「最终树指纹」「树已冻结」——**树在那一刻并不静止，只是本采样看不见 Rust 侧的动静**。此点与 §A1.1 ② 「口径只有 `.m`」是同一件事的第二次现身。

> **不许混引的两个指纹（Leader 05:54 裁定）**：本节这份是**我**在 `05:32:56.893` 用 `mtree_T_FMT_post.tsv`（956 `.m`，排除四项）**逐条重采**得到的；toolbox-lead 另有一份 `05:44:05` 的 scoped digest（`3130F017…23B2`，956/350）。**两种方法、两个时刻，各自自洽，不得互相引用或拼接**。若报告同时出现，必须各带「方法 + 时刻 + 基线文件」。
> 与之相容的一处交叉核对（**仅作旁证，不替代本节结论**）：toolbox 以他的基线 `T_ELFUN6` 为参照，得出「当前树相对 `T_ELFUN6` 只动了 `demos\signal_toolbox.m` 一个文件」；而本节以 `03:21:41` 为参照得「3 个变化 = demo + secd + sech」。两者**不矛盾**——`T_ELFUN6` 已包含 secd/sech 的改动，故以它为基线自然只剩 demo。**基线不同，差值必然不同，这不是矛盾也不是谁错。**

| 项 | 数 |
|---|---|
| 基线文件数 | **956** |
| 逐字节一致 | **953** |
| 缺失 | **0** |
| **bytes 变化** | **3** |
| bytes 同但 sha 不同 | **0** |
| **新增 `.m`** | **0** |
| **删除 `.m`** | **0** |

3 个 bytes 变化，**全部有归属，无游离变更**：

| 文件 | 基线 | 最终 | 归属 |
|---|---|---|---|
| `demos\signal_toolbox.m` | 1,489 B / `AF0FB5C7E6B968B33671056C732F74614FD0500E2C24398EC83031C2C5BC0700` | **1,485 B / `C96169A791BBC01803B6DD2F5C37F17B4FE82E45C58B5EEE5ED3352BCB4F41E0`** | **L7 demo 修法**（`:50` → 2 边过渡带） |
| `toolbox\ml-elfun\secd.m` | 469 B / `BC114DAD4298AC948B9AE74ADD9DEC1F19305AF5D85F1579F2F8E5B0520E957E` | 958 B / `BB5162BDDDE451E7610345747EFFEA2B54717C763FA00CDB8FCBA4EF19DB263C` | `TL-P0-ELFUN-3` |
| `toolbox\ml-elfun\sech.m` | 468 B / `863155B476999275E76D0A36AFF631272B9174499E005283E4114167EBD3A8B0` | 1,669 B / `8919D403B48EEA3C4ACF44A1ECEDBF3B8313FC56405F683A1532526951C5BABD` | `TL-P0-ELFUN-3` |

证据：`raw\SEG_A_TREE_DIFF_FINAL.txt`（**1,294 B** / `2915F0EC96C17C7F98F384A26402D0E93D1BEADF69DBEF113383088BB2C2029B`）

> **证据文件自身的一处瑕疵（如实说明，不做掩饰）**：该文件头里 `SAMPLED_AT=` 与 `ELAPSED_SEC=` 两个键的值被折到了**下一行**单独成行。原因是我写这个文件时用了 `"SAMPLED_AT=" + (Get-Date …),"下一个元素"` 的写法，PowerShell 的逗号（数组构造）优先级导致字符串被拆成两个元素。**两个值本身完整无损**（`2026-12-09 05:32:56.893` / `4.86`），后续所有计数行与变化行未受影响。**不重新生成该文件**，因为它的 sha256 已被本报告与消息引用；改动会制造第二个三元组（坑 74 同族）。

### A1.4 全量枚举差集（r2 补做，Leader 05:25「立刻做」）

完全复刻生成器口径（`-Filter '*.m'` + 同四项排除），纯枚举、**不占锁、无 MATLAB、不碰 `target`**。

| 项 | 数 |
|---|---|
| 基线数据行（去表头 `rel` / 注释） | **956** |
| 基线路径去重后 | **956**（无重复） |
| 基线 `#meta files=` | 956（与数据行一致） |
| 当前枚举 `.m` | **956** |
| 新增（现有基线无） | **0** |
| 删除（基线有现无） | **0** |

证据：`raw\SEG_A_ENUM_DIFF.txt`（**712 B** / `8C2115B5F2EC93540532F2B1D8589182BA67D69340AD4E92ECF77578FF9B55E9`）
（自曝：首次统计得 957，是把表头行 `rel` 计入；剔除后 956。与坑 71 同族：**先对齐口径再解读差值**。）

### A1.5 本项的限定（四条）

1. **覆盖范围**：全部断言仅限 **上述 956 个 `.m` 文件**在两个快照区间内无未申报漂移。
2. **Rust 与非 `.m` 未覆盖**：`.rs` 一个文件都不在基线内；`tests\toolbox_cases\*.json` 同样不在。
3. **exe sha 相等只是旁证**：源码改了但未重建时 exe 不变，此类漂移不显形。**禁止**据此写「无越层变更」或「源码无漂移」。
4. **时间**：只证明两个快照之间的区间；此前变更不在范围。

### A1.6 demo 修法的独立复核（**不是抄报文**）

| 项 | toolbox-lead 报 | **我独立采（约 05:33）** | 结论 |
|---|---|---|---|
| `demos\signal_toolbox.m` bytes | 1,485 | **1,485** | 一致 |
| LF / CR / 口径B | 66 / 0 / 66 | **66 / 0 / 66** | 一致 |
| sha256 | `C96169A7…41E0` | **`C96169A791BBC01803B6DD2F5C37F17B4FE82E45C58B5EEE5ED3352BCB4F41E0`** | **逐位相同** |
| `run` EXIT | 0 | **0**（9.15 s，基座 `B3569631…`） | 一致 |
| stdout | 321 B / `76D5D179BAAD…` | **321 B / `76D5D179BAADE79929242433A274AAE694ADD583179ACAB35D7835FA91EE3F78`** | **逐位相同** |
| stderr | 15 B / `59D3AFC482B1…` | **15 B / `1627D060…6101CB`** | **字节数同、sha 不同** |

**stderr 的 sha 差异必须解释清楚，不能当成不一致**：两份都是 `[VM <n> ms]` 单行（15 B），我这边 `[VM 7823.0 ms]`、他那边 `[VM 8401.0 ms]` —— 正是**坑 54**（`[VM n ms]` 非确定性 stderr）。**字节数相同即口径成立；sha 不同源于噪声值本身，不是行为差异。**

我这边 stdout 全文（12 行）：`xcorr 44.0` / `dct-idct 8.88e-16` / `convn 20.0` / `freqs 0.0995` / `upfirdn 1.0 3.0 5.0 3.0` / `pspectrum 5.0 0.5000` / `czt 0.0000` / `goertzel 16.0000` / **`kaiserord n = 73 beta = 5.653`** / `fir2 0.995` / `stft/istft 1.11e-16` / `signal toolbox demo OK`。
`n = 73` 与 MATLAB 侧 `n=73`、与我 05:1x 双向对拍（`n=73 / Wn=0.25 / beta=5.6532600000000004 / low`）一致 ⇒ **修法在 `n` 上对齐成立，不是「不报错了」就算过**。
证据：`raw\PEL_DEMO_SIGNAL_TOOLBOX_AFTER.out.txt`（**321 B** / `76D5D179…3F78`）、`raw\PEL_DEMO_SIGNAL_TOOLBOX_AFTER.err.txt`（**15 B** / `1627D060…6101CB`）。

### A1.7 新发现：**第二条 demo/MATLAB 不匹配**（我独立复核并扩展了范围）

toolbox-lead 05:31 报「改后 demo `:56` `stft(sig,32,8,4,8)` 在 R2026a 报错」。我**不只采信**，自写探针 `raw\PEL_recheck_stft_signature.m` 测**签名本身**（`-batch` 传脚本名 + try/catch，不靠退出码判红绿）：

| 格 | 调用 | MATLAB R2026a |
|---|---|---|
| P1 | `stft(sig,32,8,4,8)`（demo 现用法） | **ERR `signal:stft:TooManyValueOnlyInputs`** |
| P2 | `stft(sig,32,8,4)` | **ERR** 同上 |
| P3 | `stft(sig,32,8)` | **ERR** 同上 |
| P4 | `stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32)` | **OK**，`sizeS=[32 2]` |

⇒ **比他报的更严重**：**不是 5 参特有，3 参、4 参一样被拒**。R2026a 的 `stft` 只接受「信号 + 一个值型可选（采样率或采样时间）」再加 name-value 对；**位置式多值参数一个都不合法**。
⇒ 而 TL 侧 `run` 这份 demo **退出 0** 且打印 `stft/istft reconstruction err = 1.11e-16` ⇒ **TL 的 `stft` 签名比 MATLAB 宽**：MATLAB 拒绝的位置式实参 TL 接受。**这是 TL 侧行为差，不是 demo 写法错**（同一份 demo 在 MATLAB 侧根本跑不到这一行）。
- 证据：`raw\PEL_MATLAB_STFT_SIGNATURE.out.txt`（**324 B** / `0FD353B554B6E8CDFD769D446F4E7C40D63D74B9325F27779D40F40DD24CF42E`；`EXIT=0`；stderr **0 B**）
- **口径限定**：只证「签名合法性不同」，**未测** `stft`/`istft` 数值是否与 MATLAB 对齐。
- **对「demo 全绿」的正确读法**：TL 侧 10/10 EXIT=0 成立；**「demo 是 MATLAB 合法程序」在 `:56` 处仍不成立**。两句都要写。

### A1.8 `stft` 位置式容量边界（r3 补测，Leader 05:37「必须补这一格」）

第一批（`raw\PEL_recheck_stft_signature.m`）已证 demo 的 `stft(sig,32,8,4,8)` 被拒；但**缺最关键一格** `stft(sig,32)`，无法区分「位置式有容量上限」与「完全不收位置式值」。补测两组：

**第二批（64 点信号，`raw\PEL_recheck_stft_capacity.m`）—— 结论不可用，如实保留：**

| 格 | 调用 | R2026a |
|---|---|---|
| C1 | `stft(sig64,32)` | **ERR `signal:stft:InvalidWindowLength`**（「输入信号长度必须大于或等于窗口长度 128」） |
| C2 | `stft(sig64,32,'OverlapLength',8)` | **ERR** 同上 |
| C3 | `stft(sig64,32,8)` | **ERR `signal:stft:TooManyValueOnlyInputs`** |

> **这批的 C1 是陷阱**：`InvalidWindowLength` **长得像「语法不接受」，其实是值约束**（64 < 默认窗长 128）。若就此收工，会得出「位置式完全不收值参数」的**反向定性**。**教训：先看错误 ID 再下结论，别按错误文案的表面意思走。**

**第三批（256 点信号，`raw\PEL_recheck_stft_capacity2.m`）—— 结论可用：**

| 格 | 调用 | R2026a |
|---|---|---|
| D1 | `stft(sig256,32)` | **OK**，`sizeS=[128 5]`，`numelF=128` |
| D2 | `stft(sig256,32,8)` | **ERR `signal:stft:TooManyValueOnlyInputs`** |
| D3 | `stft(sig256,32,8,4)` | **ERR** 同上 |
| D4 | `stft(sig256,32,8,4,8)` | **ERR** 同上 |
| D5 | `stft(sig256,32,'OverlapLength',8,'FFTLength',32)` | **ERR `MATLAB:stft:notGreaterEqual`**（「FFTLength 应为具有值 >= 128 的标量」） |

⇒ **R2026a `stft` 的签名（Leader 05:54 合并口径，吸收 toolbox 精度后升级）**：
> `stft(x)` / `stft(x,fs)` / `stft(x,fs,Name,Value,…)`；**第 2 位置参是采样率（`fs`），不是窗长**；**位置式最多 1 个值型实参**，且**可与 name-value 叠加**；超过 1 个位置式值一律 `signal:stft:TooManyValueOnlyInputs`。

**这条口径同时解释了我此前读不出的现象**：`stft(sig256,32)` 得 `sizeS=[128 5]` —— 那个 `32` 被当作 **`fs`**，窗长取**默认 128**，所以列数=5、行数=128。我原稿写「容量 = x + 1 个值」只是**现象描述**，没说清「那个值是采样率」，因而读不出 `[128 5]` 的来源。
toolbox-lead 另实测出**叠加形态**：`stft(s256,8,Window=hann(32),OverlapLength=8,FFTLength=32)` ⇒ **OK**，`size=[32 10]`（**该格我未独立复核，标「toolbox 自采」**）。
⇒ 因此「位置式容量」与「name-value 支持」**不是互斥关系**，我早前「要么位置要么 name-value」的隐含表述**不成立**，以本条为准。
⇒ 故 demo 的 `stft(sig,32,8,4,8)` 属**超容量**，**TL 宽 = 未收窄位置式容量**，不是「demo 另有一处写法错」。§A5 第 4 格定性随之改为「**已确认 TL 侧签名宽于 MATLAB，收窄与否待裁**」。

**副产品：R2026a `stft` 的参数名存在性（逐格实测，错误 ID 说话）**

| 名 | 结果 | 判读 |
|---|---|---|
| `Window` | `MATLAB:stft:expectedNonempty` | **名存在**（是空值不容） |
| `OverlapLength` | `signal:stft:InvalidWindowLength` | **名存在** |
| `FFTLength` | `signal:stft:InvalidWindowLength` | **名存在**；有值约束 `>= WindowLength` |
| `FrequencyRange` | `signal:stft:InvalidWindowLength` | **名存在** |
| **`SampleRate`** | **`MATLAB:InputParser:UnmatchedParameter`** | **名不存在** —— 采样率只能走位置式第 2 参 |

成功的那条 name-value 原文（逐字）：`[S4,F4,T4] = stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32);` ⇒ **OK**，`sizeS=[32 2]`，`numelF=32`。
⇒ **toolbox-lead 报的 `UnmatchedParameter` 源自他用了 `SampleRate`**，R2026a 无此名 —— 不是「他那组参数至少一个不对」的笼统描述，而是**该名专门不存在**。

证据：`raw\PEL_MATLAB_STFT_CAPACITY.out.txt`（**682 B** / `4BB39F2B82B1C0EB353133CD1D267991A71A5C383390B988E3FAEBD26CAF66A7`）、`raw\PEL_MATLAB_STFT_CAPACITY2.out.txt`（**701 B** / `0E90EC3CE67241E94125D9FA4E6BF719C9976F3747E9D49CCB9553221222D778`），两批皆 `EXIT=0`、stderr **0 B**、单次 **≈10 s**、跑前跑后 `MATLAB=0` 与 `cargo/rustc=0`。

### A1.9 TL 侧 `stft` 是否支持 name-value（r3 追加，**推翻了「改成 name-value」这条修法**）

Leader 05:48 裁「demo 必须改成 MATLAB 合法的 name-value 形式」。**判这条能否执行，必须先看 TL 侧收不收 name-value**。实测（最终基座 `B3569631…`，`run` 探针，`EXIT=0`，stdout **330 B** / `CD3447AACBA962CA856C427C04F23B6E424A73E2330157A659C753BBDA114CFB`，stderr **14 B** = `[VM 626.0 ms]`）：

| 格 | 调用 | TL（`B3569631…`） |
|---|---|---|
| TL1 | `stft(sig,32,8,4,8)`（demo 现用法） | **OK**，`sizeS=[5 15]` |
| TL2 | `stft(sig, Window=hann(32), OverlapLength=8, FFTLength=32)`（comma-equals） | **ERR `RunMat:TooManyInputs`** |
| TL3 | `stft(sig,'Window',hann(32),'OverlapLength',8,'FFTLength',32)`（字符串键值） | **ERR `RunMat:TooManyInputs`** |
| TL4 | `stft(sig,32)` | **OK**，`sizeS=[65 1]` |

⇒ **TL 的 `stft` 完全不支持 name-value**，两种写法都死于 `TooManyInputs`，**只收位置式**。
⇒ **若按 Leader 原裁决把 demo `:56`/`:57` 改成 name-value，TL 侧立刻抛 `RunMat:TooManyInputs`** ⇒ `all_demos_run_without_errors`（`engine_contract.rs:433`）与 `demo_reports_have_expected_shape`（`src\lib.rs:474`）**双双回归红**。**这不是推测，是同一基座上的实测。**

**定性必须更正**：不能写「TL 的 `stft` 宽于 MATLAB」，准确说法是「**API 面错位**」——
- TL **位置式更宽**：收 5 参；MATLAB 位置式只收 `x` + **1 个值**（§A1.8）。
- **MATLAB 支持的 name-value，TL 一个都不支持**。
两侧各有对方没有的能力，**不是单向超集**。

**唯一交集写法**：`stft(x, fs)` —— TL OK（`[65 1]`）；MATLAB OK 但要求 `numel(x) >= WindowLength`（未给 `Window` 时默认 128，否则 `InvalidWindowLength` 属**值约束**，见坑 75）。**但两侧输出形状不同**（TL `[65 1]` vs MATLAB `[128 5]`），且该写法不再测窗/重叠 ⇒ demo 的 stft 测点等于被删掉。

**三条可行路（本报告不选边，交 Leader 裁）**：
- **(a)** demo 删掉/替换 `:56`–`:57`：最短、两侧都能绿，但 stft/istft 不再被 demo 覆盖。
- **(b)** 先给 TL 加 name-value 支持：跨层实现，须进本轮 scope 并重走 build/验收，不是「顺手改 demo」量级。
- **(c)** 保留 5 参不动，接受「**demo 不是 MATLAB 合法程序**」：零改动，但报告必须写死这句，「demo 是 spec」在此不成立。

证据：`raw\PEL_TL_STFT_NAMEVALUE.out.txt`（**330 B** / `CD3447AACBA962CA856C427C04F23B6E424A73E2330157A659C753BBDA114CFB`）、`raw\PEL_TL_STFT_NAMEVALUE.err.txt`（**14 B**）；探针 `raw\PEL_TL_STFT_NAMEVALUE.m`（1,348 B）。

> **Leader 05:50 裁 (c) 及必须写死的一句**：demo **保留 5 参、零改动**；`(a)` 会让 demo 少测 stft/istft 且要重走树指纹，`(b)` 是跨层实现、不在本轮量级。
> **写死（不许含糊、不许省略）**：**`demos\signal_toolbox.m:56`–`:57` 的 `stft`/`istft` 调用不是 MATLAB 合法程序；该段不构成 MATLAB 对齐证据，它只证明 TL 侧能执行。**
> **反向指针（Leader 05:54 要求）**：**同一句见 `docs\ERRATA.md` 的 `E-002`**。两处存放是刻意的 —— 本报告是**本轮验收视角**、ERRATA 是**持久台账视角**；互引是为了将来改一处时能查到另一处，**改一处必须同步改另一处**。
> 代价必须同时写明：**demo 作为 spec 的完整性因此受损** —— 将来任何人拿「demo 全绿」当对齐证据，都会在这一段踩空。
> 连带：`stft`/`istft` 本身的对齐缺陷**立新单**，但归层待定 —— 先查两件事：①`toolbox\signal\stft.m` 的签名原文（固定 5 参？有 `varargin`？）；②TL 的 m 解释器**是否支持 `inputParser`**（`addParameter`/`addOptional`/`parse`）。若 ①固定 5 参 **且** ②`inputParser` 可用 ⇒ **纯 L7 的 m 改动，不碰 Rust、不用重 build**；若 ②不可用 ⇒ 才轮到跨层评估。**故本条不得预先写成「跨层」**。

---

## §A2 余项（**未跑就是未跑**）

| 项 | 状态 | 说明 |
|---|---|---|
| 数值对拍（`toolbox_compare`） | **未跑** | 需 MATLAB 全量；必须先过 `check_case_count.ps1`（坑 65：空跑与全绿同形） |
| elfun 200 例在 `B3569631…` 上重跑 | **未跑** | 需同一 MATLAB runner 窗口 |
| 尺寸 / 类型 / identifier 类判据 | **未跑** | 需 MATLAB 真值 |
| 文件存在性（`.m`） | **已闭合** | §A1.2「缺失 0」+ §A1.4「删除 0」双重支持；**非 `.m` 未覆盖** |
| 全量枚举差集 | **已完成** | 新增 0 / 删除 0 |

未跑原因：均需 MATLAB 长窗口或 build 窗口，且 `toolbox_compare` 不得与构建抢锁（Leader 05:25 裁定排在 numeric 交窗之后）。**窗口未到时它们是「未执行」，不是「已通过」。**

---

## §A3 本段结论

> **段 A 的「文件级 diff / 树指纹」这一面已闭合，限定在 `.m` 范围内**：
> - 判定快照（05:21:59，demo 改前）：956 文件 / 954 逐字节相同 / 0 缺失 / 2 变化（全部 `TL-P0-ELFUN-3`）。
> - 最终快照（demo 改后）：956 文件 / 953 逐字节相同 / 0 缺失 / 3 变化（`TL-P0-ELFUN-3` ×2 + **L7 demo 修法** ×1）/ 新增 0 / 删除 0。
> **Rust 源码与非 `.m` 文件在本段未覆盖**；exe sha 相等只是旁证。
> **段 A 其余面（数值对拍、elfun 200 例重跑、尺寸/类型/identifier）尚未执行，不得据此写「段 A 通过」。**
> **「demo 全绿」：TL 侧成立（10/10 EXIT=0）；MATLAB 侧不成立（`:56` `stft` 位置式实参非法）。**

---

## §A4 附：`cargo fmt --all --check` 实跑（**不属段 A**）

- 命令原文：`cargo fmt --all --check`（`CWD=F:\软件开发\TensorLab`），`ELAPSED=0.550 s`，**`EXIT=1`（红）**
- 30 个 `Diff in` 块，**6 个文件**全在 `crates\`：`tl-commands\tests\adversarial.rs`；`tl-kernel\tests\` 的 `k2_scalar_colon.rs`、`k44_arity.rs`、`no_fake_echo_semantics.rs`、`printf_format_g.rs`、`roots_cubic.rs`
- 证据：`raw\GATE_FMT_CHECK.out.txt`（**16,932 B** / `1439A14B18F716E0945157C585CE0817411F16D0C2FC2B37C517F8EF62EEC8FF`）
- **两版三元组**：首采（控制台仍 GBK）17,687 B / `0DE9DE81…FC3E` **作废**；重采显式设 UTF-8(no BOM) 得 16,932 B。**引用必须指明版本**（坑 74）。
- **Leader 05:32 裁决**：fmt 红 = **既有存量红**，6 文件 30 diff 块全是格式化差异、与函数对齐无关 ⇒ **如实登记、单独立单、不进本轮验收判据**；但**必须进报告、不许省略**。
- **合流风险（Leader 指出）**：`adversarial.rs` 正是裁决 ① 中 `:866` 所在文件 ⇒ 将来改 `:866` 会顺带碰 fmt，两件事在该文件上合流，须一并处理。
- **因果不下**：6 个里 5 个与「29 个无执行痕迹 target」重名，但**无证据**表明存在因果，不写「因没跑过所以没格式化」。

---

## §A5 已取证 · 待裁（**不拟 `TL-` 前缀，编号待裁决 ⑪ 分配**）

以下条目**已由我独立复核到实测级**，但 Leader 05:32 明确要求**不得自建单**（会与裁决 ⑪ 的选项打架）：

| # | 事项 | 证据等级 | 关键实测 |
|---|---|---|---|
| 1 | `assignin` 后同编译单元静态读：**MATLAB OK / TL 编译期死** | 实测级（双侧三流） | `A\|assignin-then-static-read\|OK\|yy=1` |
| 2 | `eval(cc{1})` / `evalin('base',nm{1})` 花括号实参：**MATLAB OK / TL 报错** | 实测级（双侧三流） | `B\|eval-brace OK 2`、`B\|evalin-brace OK 9`；对照 `brace-then-var` 两侧均 OK |
| 3 | `kaiserord` demo 修法对拍 | 实测级（双侧全精度） | 两侧 `n=73` / `Wn=0.25` / `beta=5.6532600000000004` / `low` **逐位相同** |
| 4 | `stft`/`istft` 与 MATLAB 的对齐缺陷：**API 面错位**（TL 位置式收 5 参、MATLAB 只收 `x`+1 值；**MATLAB 的 name-value，TL 一个都不认**，两种写法皆 `RunMat:TooManyInputs`）⇒ **不是「TL 宽」、不是单向超集** | 实测级（MATLAB 两批 9 格 + TL 四格同基座） | §A1.7、§A1.8、§A1.9 |

**我的独立复核证据**：`raw\PEL_MATLAB_KAISERTRUTH_RECHECK.out.txt`（**383 B** / `9C3A553DC445EC770F9D43E4CB64F3A57587838CC4A0A07638D6207C7B062BBA`，`EXIT=0`，含我驱动的 2 行 `DRIVER|…`；探针本体 `KAISER_ML_TRUTH.m` 1,551 B / `A2FF9F9F…3F63` 未改动）、`raw\PEL_MATLAB_STFT_SIGNATURE.out.txt`（324 B / `0FD353B5…CF42E`）、`raw\PEL_DEMO_SIGNAL_TOOLBOX_AFTER.*`。
**编号状态**：**「已取证·待裁」；编号待裁决 ⑪ 后由 Leader 分配，我不占号。**

---

## §A6 窗口排布（Leader 05:32 要求「先报计划，别默默等」）

Leader 告知：numeric 现起 `-p tl-cli` build（≈13 min + 45 min 实跑）→ numeric 明发「窗口给 runtime」→ runtime 再一轮 build ⇒ 我的段 A 剩余面大概率排在 runtime 之后。**我的排布与理由**：

| 顺序 | 内容 | 为什么在这个位置 | 前置 |
|---|---|---|---|
| 0 | `fmt` / `cargo metadata` | 已完成，都不占锁 | — |
| 1 | **`xtask layers`** | 最快、无 MATLAB、只需一次短构建，**可插 numeric 与 runtime 之间的空隙** | build 锁空闲 |
| 2 | **`gui_smoke`** | 需构建但短 | build 锁空闲 + 桌面依赖就绪 |
| 3 | **`toolbox_compare` 全量** | 最贵、要 MATLAB 全量 ⇒ **必须最后**；跑前跑后都过 `check_case_count.ps1` | MATLAB 独占 + build 锁空闲 |
| 4 | elfun 200 例在 `B3569631` 上重跑 | 与 3 **共用同一 MATLAB 窗口，不另起** | 同 3 |

**两条自缚约束**：①每步开跑前都要**实测锁空闲**（`Get-Process cargo,rustc` 为空 + 记时刻），不靠「他们应该跑完了」的推断；②`toolbox_compare` **跑后自检 FAIL ⇒ 该次整体作废**，不拿它当证据。
**需要 Leader 定的**：`toolbox_compare` 那一步要 **MATLAB 独占**；numeric 的 45 min 实跑若也吃 MATLAB，两者不能并行 —— 请明确「MATLAB 归谁、给多久」。
