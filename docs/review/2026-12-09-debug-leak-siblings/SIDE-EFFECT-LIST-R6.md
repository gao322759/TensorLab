# (a) 门槛全局副作用清单（R6，2026-12-10 22:2x）

> 被测物：`docs\review\2026-12-09-debug-leak-siblings\exe-frozen\tensorlab-1A523765.exe`
> bytes 180,784,128 ／ sha256 `1A5237657C2F34E5BC45D4357F4F72F60521040E148B9EAC11C59BCC22075417`
> 判定口径：同一颗二进制，仅差一个开关（`--compat-mode matlab` = 关门 ／ `--compat-mode runmat` = 开门），**stdout 原始字节**比对（stderr 只含 `[VM n ms]`，属测量开销，不作结果差异）。
> 一格一进程、串行；`--timeout-ms 240000`。

## 1 分母定义（先写分母，再报分数）

| 语料 | 数量 | 是否本清单分母 | 理由 |
|---|---:|---|---|
| `demos\*.m`（10 个） | 10 | **是** | 仓库内可独立 `run` 的脚本，覆盖 control/fft/image/plot/stats/signal/optim/solve/matrix/hello |
| `bench\matlab_bench.m` | 1 | **是** | 同上 |
| `toolbox\**\*.m` | 529 | 否 | 函数定义文件，非可独立运行脚本 |
| `tests\sickh\*.m` | 61 | 否 | sickh harness 片段，需外部驱动与参数 |
| Rust 单测（cargo test） | — | 否 | 需构建，与 numeric 的 build-r8 争 `target` 锁，本轮**未跑**（未验） |
| 其它二进制（`tl-mcp-server` / Tauri / desktop） | — | 否 | 本颗只构建了 `tl-cli` ⇒ 这些端**未验** |

**分母 = 11 个可独立运行脚本。分子见 §2。**

## 2 全量对拍结果：11/11 逐字节相同

| 脚本 | 关门 exit | 开门 exit | stdout sha256（两态相同） | 判定 |
|---|---:|---:|---|---|
| control_demo | 0 | 0 | `E1B7D42080D367A25FCC7D1DB90FD55A9EB48990082A86634F3ECDEF1DB25DA9` | IDENTICAL |
| fft_demo | 0 | 0 | `D11200B743B2CB6AF66CAF0A28FF46B7FF29629B4BE863A331D1D272778C2BA7` | IDENTICAL |
| hello_world | 0 | 0 | `240B77BF78F79B59DE9D0A24880206C01494BE6B061ED9DFECF9AEF1E13DC5F2` | IDENTICAL |
| image_toolbox | 0 | 0 | `E2EB0EA12EA3D0F43890E30525D9415DE1F1FD4A605E12CE3EBD084C9D2C68C3` | IDENTICAL |
| matrix_ops | 0 | 0 | `1441BCA288D6A2848619E3680E3CCD2B58E3605262CDC28119AAD32511A82F79` | IDENTICAL |
| optim_demo | 0 | 0 | `E53549830F1943ADB58016E6994695CCEB5AAD4ECFDBC01F039511F4F0751457` | IDENTICAL |
| plot_demo | 0 | 0 | `AD658A62072CA11F9FE0EF035E8C7DB2EEA84C8006ECE86B8003B730784BAB18` | IDENTICAL |
| signal_toolbox | 0 | 0 | `76D5D179BAADE79929242433A274AAE694ADD583179ACAB35D7835FA91EE3F78` | IDENTICAL |
| solve_demo | 0 | 0 | `4B14C3713E8B2C78406257E1D021ACE305D0ED039B001B96975D3CFD922006D3` | IDENTICAL |
| stats_toolbox | 0 | 0 | `3F30DB6FB84B88E3F6FA9E0FCDC75221F0C29C4C562213B402E35F10832A8ECC` | IDENTICAL |
| matlab_bench | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`（空输出） | IDENTICAL |

**11/11 相同，0 差异。** 语料内**无一处**落入「此前会报 `unsupported input type char`」的路径 ⇒ 开门对这 11 个脚本**零可见副作用**。

## 3 变了的东西：逐条「谁变了 / 从什么变成什么 / 是否有害」

**(a) 是全局开关 ⇒ 改变面恰是「此前在共享入口报 `unsupported input type char` 的调用」。本颗实测该面共 13 格。**

| # | 谁变了 | 从（关门） | 变成（开门） | 是否有害 |
|---|---|---|---|---|
| 1 | `sum('abc')` | 报错 `sum: unsupported input type char; expected numeric or logical values` | `294`（MATLAB 真值 294） | **有益**，与 MATLAB 对齐 |
| 2 | `mean('abc')` | 报错 `mean: unsupported input type char; …` | `98`（MATLAB 真值 98） | **有益**，与 MATLAB 对齐 |
| 3–13 | 11 格 A1–A9 / B1–B2（corr、histcounts、tsne、boxplot、filter2×2、histogram2×2、sub2ind、qqplot、mvnrnd） | 一律 `unsupported input type char` | 各换一种**下游错误**（`name-value options must be provided in pairs` / `RunMat:CellIndexType` / `X and Y must contain the same number of elements` / `sub2ind:IndexBounds`） | **中性偏坏**：仍是错误，且不再与 MATLAB 对齐（MATLAB 这些调用多数有数值结果）。属「入口已放行、函数未支持」，已按 Leader 裁定另立二期单 |

**明确未变（门开态仍与门关态逐字相同）**：`double('abc')`=97,98,99、`numel('abc')`=3、`max('abc')` 仍报 `expected numeric or logical input`（`max` 不走共享入口）。
**默认档未变**：不传 `--compat-mode` 时 11 格 char 探针与基线 `E787A555…A8FA8` 逐字节相同（见 `DOOR-STATE-RESULT-R6.md` §1）。

## 4 未覆盖面（不得据此声称"全局无副作用"）

> **必读前提（本清单的边界声明）**：本清单分母 = 11 个可独立运行的 `.m` 脚本，**函数级副作用面不在本清单覆盖范围内**。`(a)` 是全局开关，`toolbox\` 529 个函数**被别处调用时**同样可能改变行为（例如某函数内部把 char 传进共享入口），而「函数定义文件不是可运行脚本」只解释了它们为何不作为本清单的驱动，**不构成对其行为未变的证明**。该面**由全量复跑 2930 用例承担**（platform 侧全量门），本清单不代偿、也不外推。
> 因此正确的读法是：**「11/11 相同」≠「全局无副作用」**，它只等于「仓库内可独立运行的脚本面零可见变化」。

1. **Rust 单测面**未跑（`cargo test` 需构建，与 build-r8 争锁）——本轮**未验**；按 Leader 裁定归 platform 的全量门（Step6/Step7），不进本单结单条件。
2. **`toolbox\` 529 个函数**未作为脚本驱动；它们只被上面 11 个 demo 部分覆盖 ⇒ 函数级行为**未验**，由全量复跑 2930 用例承担。
3. **其它二进制**（`tl-mcp-server`、Tauri desktop、desktop-IPC）本颗未构建 ⇒ 未验。
4. 探索性/长尾调用（未写进任何 demo 的 char 传入路径）理论存在 ⇒ 本清单的完备性只到「仓库内可独立运行脚本 + 已登记 char 探针」为止，**不外推为「全局已穷尽」**。

## 5 方法与可复算

- 采集器：`.tmp\stage\sweep_door_modes.ps1`（`-Exe/-ExpectSha256/-Tag/-Scripts/-CompatMode`；`scripts` 以 `;` 分隔绝对路径）。
- 原始件：`.tmp\stage\sweep\sweep_closed.tsv`、`sweep_open.tsv` 及 `S_<tag>_<case>.{out,err}.bin` 共 46 个文件。
- 两次独立运行的 `out_bytes`/`exit` 完全一致（第一次尝试的 TSV 当时未见于盘上，成因**未定性**；本清单数据全部取自第二次批次）。
- 复算：`powershell -ExecutionPolicy Bypass -File .tmp\stage\sweep_door_modes.ps1 -Exe <固化副本> -ExpectSha256 1A523765…5417 -Tag <t> -Scripts <分号清单> -CompatMode <matlab|runmat>`。

## 6 附：`xtask layers` 的输入未变（让「走既有二进制」这条不再算风险）

`xtask layers` 的输入是 **manifests 而非 exe**（源码 `tools\xtask\src\main.rs`：`find_workspace_manifests` 只 walk `crates\`、`apps\`，深度≤4，跳过 `.` 开头目录与 `target`/`node_modules`/`icons`；`main()` 只 `read_to_string` 这些 manifest，**不读仓库根 `Cargo.toml`**）。既有二进制 `target\debug\xtask.exe`（800,768 B / sha256 `34C0C1D8B0FF8E56C86B9F2E9BC2987D4A6D973B34B53F7B3E9EE1953067D5E2` / mtime **2026-12-07 06:03:38.834**）读到的 13 份 manifest 如下，**全部早于该 mtime**：

| # | manifest（相对仓库根） | bytes | sha256 | mtime |
|---:|---|---:|---|---|
| 1 | `apps\tl-cli\Cargo.toml` | 446 | `8BB14E0B7F246945AA43C863F12649B6D6967CA6898BD5D976A752410F54B4C7` | 2026-10-15 20:08:25.337 |
| 2 | `apps\tl-desktop\src-tauri\Cargo.toml` | 840 | `7468760E325818A7D38836273F6A889C8BD95F4D97428C84EF90C4542B8AC225` | 2026-10-16 20:26:08.327 |
| 3 | `apps\tl-mcp-server\Cargo.toml` | 465 | `5AD37318EB77290419C92117769F466D0B4B213844727DCA6D6FFB61425F42D6` | 2026-10-15 21:07:43.904 |
| 4 | `crates\tl-commands\Cargo.toml` | 512 | `C96655D5CDF3C50B58CDC3FD93A6B190A62C8FE56D21BEE7C19A104D3A1DEB1A` | 2026-10-16 00:20:03.114 |
| 5 | `crates\tl-interpreter\Cargo.toml` | 353 | `F1DC978E132B31F44FE6765F5E30054BA6C7B2B265A3FCD74FFFC24E5E98F2C0` | 2026-10-15 20:06:24.295 |
| 6 | `crates\tl-jit\Cargo.toml` | 307 | `92A584C62CE8131EA744D7603ADC3C3F0EEC9F2ECA78BE5597F04B330FF36345` | 2026-10-15 20:06:36.673 |
| 7 | `crates\tl-kernel\Cargo.toml` | 813 | `2C2D08E75621603E42484363B9C32E1D7CA8A20DF8A01A95EEFEB3EC2B06C32A` | 2026-11-12 10:47:18.454 |
| 8 | `crates\tl-linalg\Cargo.toml` | 254 | `D8BDCBE2524A2EE5CC50D24120A2F2B1E2C6AC0A84E9C95CBDEE3EFE49F25B05` | 2026-10-16 00:29:23.923 |
| 9 | `crates\tl-mesh\Cargo.toml` | 196 | `4146AE63BD9C2D0CA8E3430ECEE0CC9D0DE6667A64A628151AD7DF81FD586E94` | 2026-12-07 00:17:57.192 |
| 10 | `crates\tl-mex\Cargo.toml` | 273 | `592B91309CA5AA713480A68F8AA681A3AE65EF972D77422E50DC42183B5C8409` | 2026-10-17 09:27:26.705 |
| 11 | `crates\tl-parser\Cargo.toml` | 323 | `7D2C1246766CB8F47105F5556CEA4A8951865D6818443AEB34E0C6CDD75D64C8` | 2026-10-15 20:06:09.376 |
| 12 | `crates\tl-toolbox\Cargo.toml` | 405 | `AD00EDA5DE2C2D5BD3D92C693E07BA8B3BA092E12010082F8843C497251A2C1D` | 2026-10-17 09:27:46.785 |
| 13 | `crates\tl-types\Cargo.toml` | 335 | `8F2CEAC56B7DCAA54264FCB1DA1488E2850641E0CA392ED4E61546CBAC1DFF56` | 2026-10-15 22:16:35.083 |

- 13/13 全部早于 `xtask.exe` mtime（最晚一份 `tl-mesh` 为 2026-12-07 00:17:57，早 5h45m）。
- **须披露的反例**：仓库根 `Cargo.toml`（4,533 B / `B195886594E374A04A39A36DB21AFDACECD9845FCA527883237D135DDC77BE49` / mtime **2026-12-08 23:33:24.834**）**晚于** xtask.exe。但它**不在** `layers` 的读取范围内（见上引源码：只 walk `crates\`/`apps\`），故不影响本结论；此条按「有反例必列」写出，不做隐藏。
