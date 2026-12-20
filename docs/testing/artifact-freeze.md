# 门禁二进制固化规则（artifact freeze）

> 适用范围：所有门禁与对拍（`cargo test`、`toolbox_compare.mjs`、`gui_smoke.mjs`、黑盒 CLI 验证）。
> 状态：**强制**。自 2026-12-07 起生效。

## 1. 规则

**任何门禁/对拍开始前，先把被测二进制固化一份副本，报告只引用副本的 sha256。**

```powershell
$exe = "target\debug\tensorlab.exe"
$sha = (Get-FileHash $exe -Algorithm SHA256).Hash
$sha8 = $sha.Substring(0,8).ToLower()
$stamp = (Get-Item $exe).LastWriteTime.ToString("yyyyMMdd-HHmmss")
$dst = "target\artifacts\tensorlab-$sha8-$stamp.exe"
New-Item -ItemType Directory -Force -Path "target\artifacts" | Out-Null
if (Test-Path $dst) {
  # 已存在同 sha 同 stamp 的副本：说明固化过，直接校验，不重拷
  if ((Get-FileHash $dst -Algorithm SHA256).Hash -ne $sha) { throw "artifacts 同名副本内容不符：$dst" }
} else {
  Copy-Item $exe $dst          # 注意：不要 -Force
}
```

门禁本身跑 `target\artifacts\tensorlab-<sha8>-<stamp>.exe`，**不跑 `target\debug\tensorlab.exe`**。

报告头部必须写：`被测二进制 = target\artifacts\tensorlab-<sha8>-<stamp>.exe  sha256=<full>`。

**`target\artifacts\` 只增不改**（2026-12-07 定）：目录里每份副本都是某一时刻的**唯一证据**，一旦被覆盖，对应的那一段结果就永久失去可复算性。

- **任何情况下不得覆盖已有副本**：不开 `-Force`、不用 `Copy-Item` 覆写同名文件。主 exe 后来被重链（换了 sha 或换了 mtime），就按新的 `<sha8>-<stamp>` **另存一份新副本**，两份并存。
- **固化前必须确认源文件 mtime 稳定（≥10s 无变化）**：`link.exe` 写完 exe 后仍可能长时间持有句柄或继续写 PDB/重链（本轮 `classdef_path` 在 02:48 与 03:08 各写一次、`k41` 在 03:13 与 03:35 各写一次）。**对一个还在被写的文件做固化，复制出来的是一份废二进制**，且事后无法分辨。顺序固定为：**① 查重（已有同 `<sha8>-<stamp>` 副本？）→ ② 验 mtime 稳定（取两次 mtime 比对，间隔 ≥10s）→ ③ 再算 sha 并登记**。
- 判断「文件是否还被写」的旁证：目标文件能否以 `Read` 独占打开（`[System.IO.File]::Open(path,'Open','Read','Read')`）—— 打不开说明有进程持有写句柄，此时**不要固化**；能打开但 mtime 仍在变，同样不要固化。
- 同一 `<sha8>-<stamp>` 同名文件已存在时，**只校验不重拷**：sha 相同 → 已固化，直接用（**不重复复制**）；sha 不同 → **报错停下**（说明取 hash 与拷贝之间 exe 被改过，这是必须暴露的竞态，不是可以静默修复的小事）。
- 副本的文件名已含 sha8 + 源 mtime，**不需要**再加版本号；证书化台账（哪份副本被哪段结果引用）写在报告头部，不写进文件名以外的位置。
- 当前已有副本（**只增不改**）：
  - `target\artifacts\tensorlab-ac7ff940-20261207-003901.exe` —— 00:39:01 的 **pre-K2** 二进制，sha256 `AC7FF940F0834B422678641FD6DB93914DCD58215E06E27D452886AF8B1AEB97`，180 988 416 B；K2 探针集 438 例 **before** 的 canonical 引用。
  - `target\artifacts\tensorlab-k2after-4d49d626-20261207-033936.exe` —— 03:39:36 的 **K2 after**（隔离 target `F:\k2target` 的产物，单列不混写），sha256 `4D49D626D3E5C24A0F99F6729307EDC1A95C5504226108FD4F56AA5D7FB50600`，180 836 352 B；与上一条构成 K2 的 **before/after 对照对**（范围限探针集，非 3212 全量）。
  - 两份**均不得覆盖、不得删除**。
- **源文件锚点通则（2026-12-07 14:2x 追加，详见 §6.6(c)）**：登记源文件状态必须 **SHA-256 + 字节 + mtime(`+08:00`)** 三件齐全；**内容纯净性只由 SHA + 字节判**，mtime 只记录、不得用来推断内容；但 **mtime 同时是构建正确性的一部分**（`cargo` 按 mtime 判增量）——**"还原备份后复跑"必须用「构建耗时 ≥ 该 crate 正常量级（< 60s 视为可疑）」+「产物 mtime 晚于源文件 mtime」双判证明构建真的发生了**，否则跑的是旧 rlib。

## 2. 为什么（本轮两处实证反例）

### 反例 1：compare 段被工作树与二进制双向污染（2026-12-06/07）

- `23:33:56` compare 启动，用的是 `23:33:37` `cargo build -p tl-cli` 产出的 `target\debug\tensorlab.exe`。
- `23:35:38–23:35:41` 有 4 个 `.m` 被修改（`toolbox/optim_batch/ga.m`、`simulannealbnd.m`、`particleswarm.m`、`patternsearch.m`，各 +3 行 bounds 顺序守卫）。
- `toolbox/**/*.m` 是**运行时从磁盘挂载**的（`Engine::mount_toolbox()` 生成 addpath，无 `include_str!`、无 build.rs），所以在 compare 已启动后改 `.m` 会立刻影响后续用例。
- `00:39:01` `cargo test --workspace` 段因 `apps/tl-cli/src/main.rs`（+139/−15，新增 `--timeout-ms` 参数通路）在 `23:52:35` 被改，重编 tl-cli 并**顺带重写了 `target\debug\tensorlab.exe`**。
- 结果：compare 的 `2728 passed / 2 failed / ...` **内部不一致**（前段旧 `.m`、后段新 `.m`，且 exe 与后续 K13 探针所用 exe 不是同一份），**不得作为基线**。

### 反例 2：报告里只能靠 mtime 推断二进制身份（同轮）

- compare 那次使用的 `23:33:37` 产物 **sha256 当时没有记录**，事后只能靠 mtime 推断，不能给 sha。
- 没有固化副本 ⇒ 无法证明「这个数字出自哪个二进制」，也无法在事后复算。

## 3. 判读要点（容易看错的地方）

- **两类「中途改动」杀伤力不同，必须分开判**：
  - **`.m` 源码：热挂载，立即生效。** `Engine::mount_toolbox()` 运行时从磁盘读 `.m`，运行期间改它 → 后续用例立刻用新版本，前段用旧版本 ⇒ **同一次运行内部不一致**。
  - **`tests/toolbox_cases/*.json` 用例集：启动时一次性加载，中途改无效。** `toolbox_compare.mjs:115-116` 在启动时 `readdirSync + readFileSync` 全部载入内存，之后不再读盘 ⇒ 中途改只影响**下一次**运行；但会造成「这次统计代表的是哪个用例集版本」的口径歧义（本轮：当次 3208 例，当前树 3212 例）。
  - 反例定式：**「`.m` 热挂载 + 二进制无固化」= 该段结果作废**，不论统计本身多漂亮。
- **判断污染面要看调用依赖，不要一律全盘作废**：本轮被改的 4 个 `.m`（`ga`/`simulannealbnd`/`particleswarm`/`patternsearch`）在 `toolbox/**/*.m` 中**没有任何调用方**（命中数 0），所以污染只限它们自己的用例行；其余 454 个函数「源码意义上一致」，但因缺二进制 sha，只能降级为**参考级**，不能作基线级。
- **发起构建的 `cargo` 与实际写 target 的 `rustc`/`link` 不是同一个进程。** 判断「某进程在写哪个 target」的唯一硬证据是 `rustc` 子进程的 `--out-dir`（或 `link.exe` 的响应文件路径），不是 `cargo` 命令行，也不是 `CARGO_TARGET_DIR` 的存在与否。
  - 例：2026-12-07 曾把 `cargo build -p tl-cli`（pid 9576）误判为在写主 target，实际其全部 rustc 子进程 `--out-dir` 都是 `F:\k2target\debug\deps`；写主 target 的是另一个 `cargo test`（pid 9884）的子进程。
- **判「长构建是否在推进」不能看单个进程的 CPU，也不能看重定向日志的大小**（2026-12-07 02:13–02:32 实证；**已采纳为团队标准**，原「看 rustc 累计 CPU 增量」的判据作废）：
  - 反例：`cargo test --workspace`（pid 9884）在编 `tl-desktop` 期间，父 `rustc`（pid 3784）累计 CPU **16.9 分钟只涨 0.15s（0.015%）**，日志文件 **50 分钟零字节增长** —— 两个"静默"信号同时为 0，极易误判为卡死。实际此时它正在等自己 spawn 的 `link.exe`（pid 16076）链接 176MB 的测试二进制 + 1.1–1.5GB PDB，`link` 的 CPU 也只占 6.6% 墙钟（内存/磁盘受限）。
  - **正确判活三件套**：① `target\debug\deps` 里产物 mtime 是否持续前移（本轮序列：`timeout_stop-*.exe` 02:16:47 → `k2_scalar_colon-*.exe` 02:26:14 → `tl_desktop_lib.dll` 02:27:55 → `libtl_desktop_lib.rlib` 02:30:02 → 新 `rustc tensorlab_desktop --test` 02:30:18）；② 进程 `ppid` 是否仍挂在发起构建的 `cargo` 上；③ 是否出现**新 pid**（新 pid = 上一批已完工、进入下一批）。
  - **日志静默 ≠ 无进展**：PowerShell 的 `>` 重定向对子进程输出做块缓冲，`cargo`/`rustc` 的进度行可能长时间不落盘。要可靠的时间线只能用 `Tee-Object`/直接重定向到文件并接受缓冲，或干脆以产物 mtime 为准。
- **「跑起来了」不等于「跑的是同一个源码状态」：长构建期间的树变动会造出「单轮混合树」**（2026-12-07 nff 实证）。`cargo test --workspace` 从启动到出第一行 `test result:` 可以超过 90 分钟；这期间任何被 `rustc` 读到的文件都可能在前后半程不同版本。
  - 判据：记录构建启动时刻，再取 `git status --porcelain` 逐条比对 `mtime`，**只看「构建启动之后仍有写入」的条目**。
  - 但**不能一律判死**：要按「该文件是否进编译输入」分级——`docs/**`、`tests/*.mjs` 等非编译输入零影响；`crates/**/tests/*.rs` 新增/改动只影响该 **test target**（本例：`k2_scalar_colon.rs` 01:53 创建、02:19 才编）；`crates/**/src/**` 与 `third_party/**/src/**` 改动才会影响库层，**这类若发生在构建期间，该轮结论不得代表任何单一源码状态**。
  - 本例精确结论：`third_party/runmat/.../dispatch/indexing.rs`（K2 补丁）mtime **01:10:39** 早于构建启动 **01:25:07** ⇒ 库层全轮一致；编译期变动仅两个 test-only 文件 ⇒ 该轮标签为「含 K2 补丁的基线」，**不是 before 完整版**。
  - 附带纠正示例：`crates/tl-kernel/tests/classdef_path.rs` 是 `git M`，但 mtime `2026-11-25`，**不属于构建期变动**——「是 M」与「在构建期变过」是两件不同的事，不可混判。
- **隔离 target 的产物不进 canonical sha 台账**（例：`F:\k2target\debug\tensorlab.exe` 单列一行，标明「隔离 target，非 canonical」。**注意产物名是 `tensorlab.exe`**（`[[bin]] name = "tensorlab"`），`F:\k2target\debug\tl.exe` **不存在**，2026-12-07 曾按此错名转述过，已纠正）。
- 测试段（`cargo test --workspace`）会构建 bin target，**可能顺带重写 `target\debug\tensorlab.exe`**；即使源码未变也可能 relink。
- **runner 侧「证据自毁」陷阱**：`toolbox_compare.mjs` 为每个函数写 `target/toolbox-tests/tl/*.m`，**下一轮运行会整体覆盖**，事后无法再用脚本 mtime 还原上一轮的执行时刻。要保留执行时刻证据，只能靠日志打时间戳或固化整轮脚本目录。
- **runner 的并发不安全面是「三个共享写点」，不是两个**（2026-12-07 06:44 实证，第三点此前一直漏记）：
  1. `target/toolbox-tests/tl/*.m` —— 每函数脚本目录，整轮覆盖；
  2. `docs/testing/toolbox-report.md` —— 整份报告单文件覆盖；
  3. `target/toolbox-tests/results.json` —— 逐用例结果**单文件覆盖**，且它是事后比对/统计的输入；被插入写出后，拿到的可能是**别人那轮的用例集结果**。
  - 反例（**双向污染**，两位成员互抓对方产物）：06:25 本角色 `--only-fn`（21 例）与 platform 的 signal（137 例）同机并发 ⇒ 06:26:45 本角色报告被改写成 137 例；06:31 platform 复制 `results-after-signal.json` 时只拿到 **21 条**（`results.json` mtime 06:33:19 = 本角色那轮的落盘时刻）。
  - **串行判据（三条缺一不可）**：① 跑前 `Get-CimInstance Win32_Process -Filter "Name='node.exe'"` 必须是空表；② 跑完**在同一条命令内**快照报告（不要先跑后复制）；③ 核对 `results.json` 的 mtime **等于本次启动时刻**，不等即被人插写 ⇒ 该轮作废重来。
  - 推论：**任何"看似串行（起跑时间晚于对方结束）"的轮次也不能自动信**——只要同期还有第二个 runner 在动，写盘时刻就可能交叉。结论必须带上"当时 node.exe 为空"的证据才有基线资格。
- **`CRASH` 与 `TIMEOUT` 不是同义词，别混判**：runner 的标签取决于**谁先超时**。**runner 的整函数预算是 120s**（`caseTimeoutMs = getArg("--timeout","120")*1000`），而 **CLI 内建默认超时 30s**（`tl-commands/src/lib.rs:75`，退出码 124，`+5s` 硬看门狗）。所以任何一个累计 >30s 的整函数 run，**必然是 CLI 先自超时退出 124 → runner 归类 `CRASH`，拿不到 `TIMEOUT` 标签**。看到 `CRASH` 先分辨「真崩溃」还是「CLI 内建超时被当成崩溃」。（本轮 `bvp4c`：`CRASH -> case-by-case [HH.....]`，实测默认预算下复现 exit 124 / 31.41s。）
  - 顺带：逐用例重跑的预算是 `Math.min(caseTimeoutMs, 30000)` = **30s**，与 CLI 的 30s **同量级竞争**，`H`（hung）说明是 spawnSync 抢先杀。
- **`last-run.log` 是单文件覆盖写的**：`run()` 把每次调用的 stdout/stderr 都写进同一个 `target/toolbox-tests/last-run.log`（`openSync(..., "w")`），**下一次调用即覆盖**。因此进程被杀/崩溃时的输出**事后不可取**；`run()` 也不保存退出码（只有 `crashed = status !== 0` 布尔），`run-status.json` / `FAILED.md` 也不含逐函数退出码 ⇒ 事后**无法判定某次失败是 124 还是真崩溃**。要保留就得让 runner 落逐函数 `{name, status, elapsed}`。
- **实测与推断必须分栏**：报告里凡是因果解释（「因为负载/因为预热/因为并发」），必须与实测数字分开写，并标明哪部分是推断。本轮曾把「30s 预算在负载下不够」写成已确认事实，实际复跑在负载下也只花 6.23s，反而削弱该解释 —— 该结论已降级为「未定性」。
- **runner 控制台输出字段含义（2026-12-07 两次实证：一次报对、一次报错，故写进治理文档）**：
  - `> MATLAB R2026a (N cases)`（`toolbox_compare.mjs:479`）里的 **`N` 是 `mlCases.length`** —— 即 **"有 MATLAB 对照的子集"**（`matlab:true` 且未被 `GRAPHICS_RE` 剔除，`:300-302`；`GRAPHICS_RE` 命中会被降级为"无对照"，并在 `:481` 单独打印 `> 跳过 M 个绘图用例`）。**它不是用例分母**，尽管它带 `>` 前缀、位置最显眼。
  - **分母取报告汇总表的「用例」行**（= `caseList.length`），或用 `tests/toolbox_cases/*.json` 静态点数。两者之差 = `matlab:false` 的用例数。
  - 实证（signal 分类，`trace 20261207-051034`）：控制台打 `(116 cases)`，**分母是 137**；差集 21 条 = `istft`/`stft`/`pspectrum` 各 7 条 `matlab:false`。**137 = 116 + 21**，且 `PASS 89 / WARN 33 / SKIP 15` 相加 = 137。
  - 硬判据：**桶相加 ≠ 分母的报告一律视为无效**（本项目已出现过 `3208 vs 3212`、`WARN 152 vs 案级 151`、`parity §二/§三/§四` 三处聚合互相矛盾）。写报告时先加一遍再落笔。
  - 另注：`--only-fn kaiserord` 这类子集运行的报告头部会带「本报告是子集运行」提示，其分母是该子集的用例数（如 8），不能与分类分母混用。
- `docs/testing/toolbox-report.md`（12-04 那份）**已作废**：它早于用例集改动、且其头部版本号与用例集不同源。**不要再引用它的任何统计**；当前有效数据只认「固化副本 + 冻结树」跑的 FINAL-REGATE。

## 4. 与「测量指纹」的关系

- 工作树指纹（HEAD + `git status --porcelain -uno` 计数 + `git diff` sha256）只能证明**源码**一致，**不能**证明二进制一致。
- 两者必须同时记录：`指纹`（源码）+ `固化副本 sha256`（二进制）。缺任一条，该段结果按「内部一致性未证明」处理。
- 若测量期间工作树发生变动，必须写清**哪一段用的是变动前、哪一段用的是变动后**，不得笼统写「期间有变动」。

## 5. 相关位置

- 本轮 compare 作废与指纹分段说明：`docs/review/2026-12-06-gates-v0.8.md`（REST 段）。
- K13 定位（为什么 `optim_batch` 下四个求解器会错绑，且它使该批 compare 结果更不可用）：`docs/review/2026-12-07-K13-batch-optim-fail-定位.md`。
- 用例集漂移核查（22 条输入变更 / 8 个 id 重编号）：`docs/review/2026-12-07-case-set-drift.md`。

---

## 6. 度量基础设施变更登记

> **行号与字节口径（全文件统一，2026-12-07 14:5x platform 定）**：本文件总行数一律用 `(Get-Content -Encoding UTF8).Count` 口径（与 `[IO.File]::ReadAllLines` 一致），行号即该口径下的 1-based 行号。
> **不要用 `split("`n")` 计数**：本文件以换行结尾，`split` 会多算一个末尾空串（同一次统计会得到 387 vs 388 两个数，2026-12-07 14:54 已实际发生过一次口径分歧）。
> 行尾统一 **LF**（无 CRLF）；文件**无 BOM**；每次改动后应记录 `sha256 + 字节 + 行数` 三元组以自证"改的是哪一版"。


> 本节登记**改变「量什么」或「怎么量」**的改动。与固化二进制（§1-§2）同属「尺子」，改动必须留旧值→新值、证据、复现方式。
> 一律**只增不改**：已登记条目的错误用追加「更正」的方式修，不覆盖原文。

### 6.1 2026-12-07：runner 解码从 GBK 改为 UTF-8 + fatal（`tests/toolbox_compare.mjs`）

| 项 | 内容 |
|---|---|
| 改动点 1 | `:496` `run(...)` 第 5 参 `"gbk"` → `"utf8"`（MATLAB 批处理调用的解码编码） |
| 改动点 2 | `:367` `new TextDecoder(encoding)` → `new TextDecoder(encoding, { fatal: true })`，解码失败时退回非 fatal + `console.error` 告警 + `trace({phase:"decode", kind:"decode-not-fatal"})` |
| 溯源 | `git log -S'"gbk"'` → **`a307cad`**（2026-11-12 19:57，TensorLab 0.3.0 release）⇒ **自 0.3.0 起所有归档日志 `last-run-<stamp>.log` 的 MATLAB `message` 都是坏的** |
| 为什么是缺陷 | MATLAB `-batch` 的 stdout/stderr 是 UTF-8 字节（`feature('DefaultCharacterSet')`=`UTF-8`，`spawnSync` + fd 直写不经 shell 转码）。用 GBK 解 UTF-8 会把三字节汉字按双字节切开，产生 `U+FFFD` 且**第三字节永久丢失**（`。`=`E3 80 82` 的 `0x82`）⇒ 是**有损**，不是「只是显示难看」 |
| 为什么加 fatal | 非 fatal 解码把坏字节静默替换后照常写进 `results.json`/归档，现场没有任何报警，只能事后数 `U+FFFD`。fatal 把损坏变成当场可见的事件 |

**验证（A 轮，串行、单实例；同批 `--category signal`）**

| 指标 | 改动前 | 改动后 |
|---|---|---|
| 跑次 | trace `20261207-055825`（05:58:25 → 06:03:11） | trace `20261207-064135`（06:41:35 → 06:43:02） |
| 汇总 | `89 passed, 0 failed, 0 timeout, 0 crash, 33 warn, 0 known, 15 skipped` | **完全相同** |
| `results.json` | 674 865 B，`U+FFFD`=**26**，`?`=0 | 674 541 B，`U+FFFD`=**0**，`?`=0 |
| 归档日志 | `last-run-20261207-055825.log` 230 136 B，`U+FFFD`=**24** | `last-run-20261207-064135.log` 229 026 B，`U+FFFD`=**0** |
| `decode-not-fatal` 事件 | —（旧版无此路径） | trace 中 **0 条** |

**逐条 diff（137 例 vs 137 例）**：`onlyBefore=0`、`onlyAfter=0`、`verdict 差异=0`、`field 差异=17`——**17 条全部是 `ml.error` 文本**，且每一对都是「旧=乱码 / 新=正确中文」（如 `SHAPE 蹇呴』涓? 'full'` → `SHAPE 必须为 'full'、'same' 或 'valid'。`）；另有 1 条 `detail` 因同一原因变化。⇒ **数值/判定层 0 差异，差异只落在 message 文本层。**

> **字符修复记录（2026-12-07）**：本行原本含 **1 个已损坏字符 `U+FFFD`**，位置在**「乱码样例」内部**——即 `SHAPE 蹇呴』涓? 'full'` 这一段的坏字节处（**不是**正文的因果连接处；正文那个 `⇒` 本来就是好的）。**原字符不可知、无法还原**，现按该段其余乱码样例的写法补为 ASCII `?`（与其原始损坏语义一致）。**不是还原，是补写，特此留痕。**

**注意（口径）**：未做「把代码改回 gbk 再跑一轮」的第二轮 A/B——改回坏状态有残留风险，收益低于风险。上述证据（同批命令、单实例、逐条 diff、文本层 17 条一一对应）足以支撑结论；**若日后有人质疑，应新开一次受控 A/B，不要在脏树上跑**。

**防回归**（任何一项失败即视为回归）

```powershell
# 1) 不得出现 GBK 解码：命中数必须为 0
Select-String -Path tests\toolbox_compare.mjs -Pattern 'new TextDecoder\("gbk"\)' | Measure-Object | Select-Object -ExpandProperty Count
# 2) 不得出现非 fatal 解码：:367 必须带 fatal:true
Select-String -Path tests\toolbox_compare.mjs -Pattern 'fatal: true'
# 3) 跑一次后检查有无静默降级
Select-String -Path target\toolbox-tests\run-trace-*.jsonl -Pattern 'decode-not-fatal'
```

**报告硬要求**：凡本轮之后的生产报告，必须显式写出 `decode-not-fatal` 条数——**即使是 0 条也要写 0 条**，让读者知道这项被检查过。否则「runner 已用 fatal」会被误读成「不可能再丢字节」，而实际存在回退通道。

### 6.2 2026-12-07：用例集版本冻结（`tests/toolbox_cases/*.json`，32 个）

**为什么必须全量冻**：`tests/toolbox_compare.mjs:158` `readdirSync(casesDir).filter(f => f.endsWith(".json"))` ⇒ **目录下全部 json 全量加载，无白名单、无排除项**；`:159` 一次 `JSON.parse` 全部 32 个仅 10 ms。**只冻其中几个，剩下的改了没人知道**，而分母是按全部用例算的。

| # | 文件 | 字节 | mtime (UTC+0) | SHA-256 |
|---:|---|---:|---|---|
| 1 | `audiovideo.json` | 9338 | 2026-11-25 15:26:30 | `9A8FD58A2D67328FF87B9F91E6828576485B3ABFFE3F220ABFBCDBF034617718` |
| 2 | `configtools.json` | 1105 | 2026-11-24 22:37:25 | `3B1564D6103CC88D8DB42364198CE6E344EC39529F288E0CA8DB94A433A35516` |
| 3 | `control.json` | 19886 | 2026-12-06 20:31:30 | `6D0476CE2210E1ABB955C5BF54910B5FD2ACE17EA4506321C00A712A48F167B7` |
| 4 | `datafun.json` | 17827 | 2026-12-03 12:58:36 | `A2280FC196CCA2D315DF04204BC75AC79C778E38E52BAE38E1DD127D7D9934DF` |
| 5 | `datatypes.json` | 6753 | 2026-11-25 07:31:45 | `65F2FB230D2B6D3C90BB134984A448DA6582E543DD425BA2E78627F4A595CB21` |
| 6 | `elfun.json` | 13508 | 2026-11-22 03:43:00 | `B0537368511B3EE1CFCF27A1F8F6D118A72FC0DCE69AA5155D851D3444DA7321` |
| 7 | `elmat.json` | 10479 | 2026-11-22 05:03:15 | `4E5DC8005622A965BF35A97670E9E6A493F1C3721DF1403D96A88C6E429895E3` |
| 8 | `funfun.json` | 41652 | 2026-11-26 13:02:47 | `351D89D48A7EC13B9EC725F20B6DE8E5DD1E50C36D5147F74C6E1A21B0530F0A` |
| 9 | `general.json` | 1780 | 2026-11-22 12:18:42 | `61DCE79EF209012C18A47DBE224FA90DAC55BA52C20E6692148F73BFE1A85672` |
| 10 | `graphics.json` | 5032 | 2026-11-25 08:45:17 | `5F85DA1C055FA9D40111111355CB633D409114D5E6C5D7995BD7E1737036886C` |
| 11 | `image.json` | 14539 | 2026-10-18 15:07:16 | `E47A5B5B1F7A1C1DC19D3E3D6A7B2F738EF1B1C382BA42B466F82B6210ED364C` |
| 12 | `images.json` | 8723 | 2026-11-25 10:37:45 | `4E7B27D8C9AFE808C00E5056F43962F9560E565A1064BD8D3EDDB6506E84229E` |
| 13 | `images_nongraphics.json` | 680 | 2026-11-22 13:11:52 | `DAF081A151708F2B6487E5B2338733148D906E8FD199EE2216CFFFC9CDDBBE95` |
| 14 | `indexing.json` | 669 | 2026-11-22 12:55:06 | `D724A83B91989F9CFA7071CC87078BA9494540F30B09C0E4EC19E8128CBB4A8D` |
| 15 | `io.json` | 18537 | 2026-11-25 13:05:59 | `9D765A031C74A2EC4997E13A6130FDBDBA8EE6A91DCEB8576CBCB0BC0E332A8E` |
| 16 | `iofun.json` | 5088 | 2026-11-25 13:05:59 | `6E4D97BF5B9D5AAC9D1E0787AB0014D61765E1C1FA02BF864ED1668C75EE595F` |
| 17 | `lang.json` | 6314 | 2026-11-22 08:16:56 | `E7CD03D5C3CE5E3F451C59E06F6EAABD372AFC85956E51AE1FE1B8B9302CCEFE` |
| 18 | `matfun.json` | 51205 | 2026-11-24 22:51:47 | `E9AAB19A4794DB6E243E25FABD3EEFB99B1B909B38DB3CD3473EC53FB23F72EF` |
| 19 | `mathvalidator.json` | 2249 | 2026-11-22 12:55:05 | `8FFF44D15C56CBCEAD05310C5DCC1C55E6AF54956B3E4EB99D1AC876F4C1DC43` |
| 20 | `matlab_im.json` | 3013 | 2026-11-24 20:34:05 | `EC822A975716DD70EB2BEA27AE997CEBCE4C954438FACAC3E62D1853619010F4` |
| 21 | `matlab_sci.json` | 13153 | 2026-11-24 17:47:31 | `5AC9DFCB0E3978F0741F7C1D08A2E2D2D7615251C75468979A7F2F140107893A` |
| 22 | `numerics.json` | 5805 | 2026-11-14 13:32:04 | `BE053AA7C017C127D1AF0239222375BA24913AD49119942B0B647A514391F41A` |
| 23 | `ops.json` | 8468 | 2026-12-03 12:58:36 | `4A9035CEBCA41562FC90D6DA8F303F9B9EEF754DA44CB887F5A1561CA3545C76` |
| 24 | `optimization.json` | 7614 | 2026-12-06 20:05:11 | `EF90E3ED56761999537F71B5CFA99755EB206E255D801C728964349B6D0464CB` |
| **24′** | **`optimization.json`（2026-12-07 10:59 变更后）** | **7614** | **2026-12-07 02:59:17 (UTC)** | **`E5F98B1695EEC711940DE88D4F8C51CEBD4618701A4AAD83223FAC28B0E03FB2`** |
| 25 | `oss.json` | 5941 | 2026-11-25 13:35:19 | `7F6080A22B071BBB0F7E0EF20F983A7BA95D7C09098E7EAA70DA911E35CB6F95` |
| 26 | `polyfun.json` | 17938 | 2026-11-22 09:50:56 | `73800306F383DE08FA9EF81B2E4B0B1FAE6B3F2309B28CA86E6A172A670597CA` |
| 27 | `signal.json` | 11104 | 2026-12-06 21:09:53 | `69270BE46267B9296557844872CDFAED7E9F2E989F9D7D54DAEEFFEEB2954C31` |
| 28 | `sparfun.json` | 23732 | 2026-11-22 05:32:12 | `3F20EA7C29A3D6BF7A6EFC8F303F51F884EFBC21B8FCA5DB0B9746E949FD606F` |
| 29 | `specfun.json` | 15330 | 2026-11-22 04:46:46 | `D8936AFEB15E39B123AF9C7F5EC23D45D13B3CC63F6D1304694B4BC4016106A9` |
| 30 | `stats.json` | 9068 | 2026-12-06 20:05:27 | `F81A5F2136AFC4C4D9C11447B9F0AEBC5EAA266520D0F0BEF9B2C69CA57C2AF1` |
| 31 | `strfun.json` | 8868 | 2026-11-25 11:32:41 | `8773347D6B896413D4F61A919378EA42D6558DB996433E4164FA06322C6F2F44` |
| 32 | `timefun.json` | 6730 | 2026-11-22 06:44:32 | `3A493BB9B59DAFE6B52EF69144E952CBDE686099AFD49E39F2A544D98C6F1598` |
| — | **合计 32 个** | **372 128** | — | — |

> mtime 为 UTC+0；本机（UTC+8）显示值 = 表中值 + 8 小时。

**规矩（本节生效后立即适用）**：

> **任何 case json 改动必须同时记录：旧 SHA → 新 SHA、改动用例名、原因、批准人。**
> **没有这条记录的改动，其产出的任何跑分不得作为权威口径。**

**已改文件的冻结状态（2026-12-07 09:30 起生效）**：`control.json`、`optimization.json`、`stats.json`、`signal.json`
四个文件的 mtime 均晚于 01:23（04:05–05:09），**是本轮所有口径漂移的直接来源**。自本条生效起：
**这四个文件冻结，后续任何用例文本改动（含只改 `matlab` 字段）必须先过人工评审门，并在本节登记旧 SHA → 新 SHA 与批准人。**
`TL-FULL-FROZEN-RERUN` 跑前跑后各校验一次哈希，不一致即作废该轮。

**为什么是哈希而不是 git**：该目录在 git 里**只有 `a307cad`（2026-11-12）一次提交**，此后全部改动都在工作区。
⇒ **文件 SHA-256 是目前唯一可用的版本锚点**；一旦工作区被覆盖，就只能靠本节这份快照复原"当时是哪一版"。

> **只增不改（硬规矩）**：上表 32 个文件的 SHA 快照是 **2026-12-07 10:0x 时点**的值。
> **此后任何变化必须在本节追加新行（新 SHA + 时点 + 改动原因 + 批准人），不得覆盖旧行。**
> 覆盖旧行等于毁掉证据——别人将无法证明"当时到底是哪一版在跑"。

**现有技术债（如实登记，不掩盖）**：git 全仓**只有 `a307cad`（2026-11-12）一次提交**动过 `tests/toolbox_cases/`；此后全部改动都在工作区、**未提交** ⇒ **11-12 之后没有任何一版用例集可从 git 复原**。01:23 版只能靠 `C:\Users\Public\k2ml\ml_all.m`（438 例的行为快照，**无 `compare`/`tol`/`matlab` 字段**）部分还原。详见 `docs/review/2026-12-07-case-set-drift.md`。

**与「用哪一版参照」的关系（必须写进报告）**：

> `toolbox_compare.mjs` **每次现场跑 MATLAB 取参照**（`runMatlabBatch`）⇒ 其跑分**不受**用例集版本漂移影响；
> `C:\Users\Public\k2ml\ml_out.log`（01:23）是 **K2 六桶 / 74 条的专属参照** ⇒ **仅该分析需要版本声明**。

### 6.3 2026-12-07：runner 非并发安全（实测差 12 条）

**三个共享点，每轮覆盖**：

1. `target/toolbox-tests/tl/*.m` —— 逐函数脚本目录，下一轮**整体覆盖**；
2. `docs/testing/toolbox-report.md` —— 报告单文件，每轮覆盖；
3. `target/toolbox-tests/results.json` —— 结果单文件，每轮覆盖（**最容易被忽略的一个，本轮实测就是被它坑的**）。

**实测**（toolbox，`--only-fn normfit,ss2zp,tf2zp`）：一轮得 **3 PASS / 15 FAIL / 3 WARN**，串行重跑同一命令得 **13 PASS / 4 FAIL / 4 WARN** —— **差 12 条**，原因是该轮进行中有另一个 runner 实例并发跑，互相覆盖了 `tl/*.m`。

**规则**：

> **同机同时只允许一个 runner 实例。** 并行跑会产生互相污染的结果。
> 启动前确认空闲：`Get-CimInstance Win32_Process -Filter "Name='node.exe'"` 为空表；
> **跑完立即**把 `results.json` / `last-run.log` 复制到独立路径存档（不要等下一轮，否则会被覆盖）。

**口径（勿扩大化）**：并发污染**只影响「同一时间窗内两轮结果互相覆盖」，不影响单轮本身的正确性**。判定某一份跑分是否可用，看的是「该轮进行期间有没有第二个实例」，不是「这台机器跑过多少轮」。

**时序取证方法**：`target/toolbox-tests/run-trace-*.jsonl` 的 mtime + 大小可判定重叠。本轮实例：`062507`(5 603 B, 06:26:45) 与 `062518`(1 121 B, 06:25:40) 重叠 ⇒ 先后作废；`055825`(8 821 B, 06:03:11)、`064135`(5 603 B, 06:43:02) 各自窗口内无第二个 trace ⇒ 单实例。

**待办（已获批准但未实施，须单独提交）**：runner 启动时写 `target/toolbox-tests/.runner.lock`（含 pid + 时间戳），检测到活跃实例即**直接退出报错**，不静默覆盖。**该改动不改变任何比对逻辑，不得与 §6.1 的编码修复混在同一次提交里。**

### 6.4 2026-12-07 10:59：用例集已批准变更（`TL-CASES-APPROVED-EDITS`）

**批准人**：用户，2026-12-07 10:26。**执行人**：platform-eng-lead。**完整登记**：`docs/review/2026-12-07-case-set-approved-edits.md`。

| 文件 | 旧 SHA → 新 SHA | 变更内容 | 批准 | before → after |
|---|---|---|---|---|
| `optimization.json` | `EF90E3ED…464CB` → **`E5F98B16…03FB2`**（字节数同为 7614，mtime `2026-12-07 02:59:17 UTC`） | `optimget` 的 `v=optimget([],'MaxIter',7);` **从 `abnormal` 移入 `boundary`（文本一字未改）**，`abnormal` 仅剩 `v=optimget(opts,'Missing');` | 用户 2026-12-07 10:26（B 项） | `optimget` 6 passed + 1 warn → **7 passed + 0 warn** |
| `signal.json` | `69270BE4…54C31` **未变**（本任务**未改**该文件） | `kaiserord` 7 条输入迁移（`f` 由含 Nyquist 端点的「频带边界」改为过渡带边界）**已于 2026-12-06 21:09:53 落在工作区**，本次属**追认 + 留痕**，不新增编辑 | 用户 2026-12-07 10:26（A 项，追认） | `kaiserord` **8 passed + 0 warn**（变更前后一致，本任务未改文件） |
| `control.json` | `6D0476CE…F167B7` **未变** | `allmargin` 5 条**只登记不动文件**：保留 `matlab:false`、不移出、不删除，标「control/ctrlanalysis，V2.0」 | 用户 2026-12-07 10:26（C 项） | 无跑分变化（未改文件、未参与对拍） |

**`kaiserord` 现状必须写清（避免后人以为还有 7 条待迁移）**：工作区当前是 **8 条**（normal 3 / boundary 2 / abnormal 3）。

**单独一条来源标注（不得混进用户批准的 7 条迁移清单里）**：
`tests/toolbox_cases/signal.json` → `kaiserord` → `abnormal` 的第 3 条
`[n,Wn,beta,ftype]=kaiserord([0 0.4 0.5 0.9],a,dev,2);`
= **由 toolbox 在用户批准之前加入（`git diff` 中为 `+` 行），不在用户 2026-12-07 10:26 批准的 7 条迁移清单内；经 platform 实跑验证为有效 abnormal 用例**（MATLAB R2026a 报 `signal:kaiserord:InvalidDimensionsLengthF`：F 的长度必须为 2*length(A)-2）。
**处理**：经 Leader 2026-12-07 11:04 裁定**保留**（删除会丢覆盖，保留 + 登记才可核），并将作为附录项上报用户；**未改其输入、未删除**。

MATLAB R2026a 逐条实跑（`probe_kaiserord_cur.m`，16.1 s）：**normal 1–3、boundary 4–5 全部不报错**（`n=73/146/74`、`Wn=0.45/0.225/[0.25;0.65]`、`beta=5.65326`），**abnormal 6/7/8 报错属设计**（`signal:kaiserord:InvalidRange` / `shared_signalwavelet:util:integer:ArgumentMustBeIntegerValued` / `signal:kaiserord:InvalidDimensionsLengthF`）。

> **口径（Leader 2026-12-07 11:04 定稿，凡引用必须用这句）**：
> **5 条合法用例（normal-1/2/3 + boundary-4/5）不再报错；abnormal-6/7/8 报错属设计（正确）；`--only-fn kaiserord` 8/8 PASS。**
> **禁止**写成「7 条全不报错」——那会把 abnormal 的设计行为读成缺陷。

**id 位移必须记账（`seq` 跨 kind 累加）**：`optimget-abnormal-7`（`[]` 那条）→ **`optimget-boundary-6`**；`optimget-abnormal-6`（`'Missing'` 那条）→ **`optimget-abnormal-7`**。**报告数字前先核对 id 指向哪条文本**，不要按 id 字符串做跨版本比对。

---

### 6.5 2026-12-07 13:3x：极点顺序 4 条登记为 **known-difference**（用户裁决 C＝不可对齐，不再尝试实现层复刻）

**裁决**：用户 2026-12-07 选 **方案 C（登记为不可对齐的已知差异）**；A（本机拉 LAPACK，无 gfortran/gcc/make、`Cargo.lock` 无 lapack/blas）与 A2（纯 Rust 实 Schur，24 条真值表 V1/V2 均 16/24）均已判死。
**依据文档**：`docs/review/2026-12-07-lapack-eig-feasibility.md`、`docs/review/2026-12-07-a2-pure-rust-schur-order.md`、`docs/review/2026-12-07-a2-probe-results.md`、证据包 `docs/review/2026-12-07-pole-order-4fail-evidence.md`。
**用例侧事实（先核过才敢叫"差异"）**：这 4 条全部 `matlab:true`（`control.json`，`tol=1e-8`），**真的与 MATLAB 比过且不同** ⇒ 构成 known-difference 的前提成立（**未比对的情形不得叫差异，只能叫"未校验"**）。
**数字来源**：A10 真实跑 `docs/review/2026-12-07-a10-finalexe-k2done-evidence/a10-finalexe-20261207-071512.results.json`（`tensorlab-k2done-cfc6235d…exe`，13 PASS / 4 FAIL / 4 WARN）。

| 用例 id | 性质（**两组不得合并计数**） | 实测量值 | 排序后差 | 登记结论 |
|---|---|---|---|---|
| `ss2zp-normal-3` | **①集合相同、仅顺序不同** | ML `[-2,-1]` / TL `[-1,-2]`；runner `p: abs=1.000e+0 rel=5.000e-1` | **0** | known-difference（顺序） |
| `tf2zp-normal-1` | **①同上** | ML `[-2,-1]` / TL `[-1,-2]`；`abs=1.000e+0 rel=5.000e-1` | **0** | known-difference（顺序） |
| `tf2zp-normal-3` | **①同上** | ML `[-3,-1]` / TL `[-1,-3]`；`abs=2.000e+0 rel=6.667e-1` | **0** | known-difference（顺序） |
| `tf2zp-boundary-5` | **②集合不同：ML/QR 在三重根上的舍入** | TL 精确 `-1,-1,-1`；ML `-0.99999671 ± 5.697e-6i` + `-1.00000658`；`abs=6.578e-6 ≈ 1.09×eps^(1/3)`（`eps^(1/3)=6.055e-6`） | 非 0 | **单列**：known-difference（数值噪声），**即使顺序全对齐也仍会差** |

**判定归属不变（重要）**：**本次登记不修改 runner、不改 tol、不改比对口径（排序后再比＝方案 D，已被用户否）、不改断言、不删用例。** 因此这 4 条在报告里**仍然是 `FAIL`，不会变成 `KNOWN`** —— 「known-difference」是**登记性质**，不是分桶结果；把 FAIL 真转成 KNOWN 需要改 runner 分桶逻辑，属需用户批的"改尺子"。
**边界声明**：本登记**不声称 TensorLab 的极点顺序已对齐 MATLAB**，只登记为**不可达**；`roots`/`tf2zp`/`ss2zp`/`zp2ss` 的实现本轮**未改**。

---

### 6.6 2026-12-07 14:2x：**锚点更正 + 通则（mtime 不只是锚点，还是构建正确性的一部分）**

#### (a) 被更正的事实：`run.rs` 内容没变，mtime 变了

| 项 | 原记录（12:2x） | 实测现值（14:4x） | 是否变化 |
|---|---|---|---|
| 路径 | `third_party/runmat/runmat-core/src/session/run.rs` | 同 | — |
| 字节 | 94 099 | **94 099** | **未变** |
| SHA-256 | `E241508DCF025531B90EDE32538F1A13C89FE902343736CBF82CF34C9F742B9D` | **`E241508D…742B9D`（同一个）** | **未变** |
| mtime（`+08:00`） | `12:21:14` | **`14:21:55`**（UTC `06:21:55`） | **变了（+2h00m41s）** |

**原因（已查明，不是编译产物、不是编辑器误触）**：一次 `Copy-Item` 把备份**还原**回原路径时，把备份里的 **mtime 一并还原**了（`Copy-Item` 保留源文件的 `LastWriteTime`）。内容逐字节相同（SHA 未变）⇒ **这次 mtime 变化不代表任何代码改动**。

#### (b) 但它造成了真实后果（这才是要登记进本节的理由）

`cargo` 的增量判定看 **mtime**（不看内容哈希）。mtime 被拨到"未来/更新"后，下一次构建会认为**依赖未变、无需重编**：

- 实测现象：一轮构建 **4 秒**跑完（正常改 `.rs` 后的重链是分钟级）；
- 实际后果：跑的是**变异态的旧 rlib**，而不是工作树当前的源码；
- 危险点：**报告里 sha/字节全都对得上**（因为文件内容确实没改），但**跑出来的二进制跟源码不对应**——这种错误用现有锚点表**查不出来**。

#### (c) 通则（本节生效，适用于所有锚点与"还原后复跑"）

> **规则 A**：**mtime 既是锚点，也是构建正确性的一部分。**
> 登记一个源文件的状态，必须同时记录 **SHA-256 + 字节数 + mtime（`+08:00`）** 三件；**内容纯净性只能由 SHA + 字节判，mtime 只记录、不用来推断内容**。
>
> **规则 B**：**任何"还原备份后复跑"都必须证明构建真的发生了**，两条同时满足才算：
> ① **构建耗时**达到该 crate 的正常量级（**< 60 秒一律视为可疑**，必须查 `target/**/*.rlib` 的 mtime 是否真的刷新）；
> ② **产物 mtime** 晚于被改源文件的 mtime。
> 只满足一条就断言"已重编"= 无证据。
>
> **规则 C**：还原备份后，**要么用 `cargo clean -p <crate>`／`touch` 显式刷新 mtime，要么直接 `cargo build` 前删掉对应 `.rlib`**；不要指望 `cargo` 自己发现"内容一样但 mtime 变了"——它不会。
>
> **规则 D**：登记 mtime 变化时必须写**原因**（谁改的、什么动作）。"mtime 变了但不知道为什么"本身就是要上报的风险项，不得省略。

### 6.7 2026-12-07 14:3x：用例集变更（`TL-CASES-SEED-AND-MOVE` ＝ `freqs` 移位 + 2 条随机用例固定种子）

**批准来源**：用户 2026-12-07 13:16 四张单之 `TL-CASES-SEED-AND-MOVE`（移位 + 固定种子）；Leader 2026-12-07 13:52 复述边界：**用例侧可做，若要改 runner 的随机源注入就算改度量代码、须先报**。本次**未动 runner 一行**。

| 文件 | 旧 SHA → 新 SHA（字节数） | 变更内容 | before → after（实跑） |
|---|---|---|---|
| `tests/toolbox_cases/signal.json` | `69270BE4…B2954C31`（11,104） → **`C6CE042A…D91342F9`**（12,068） | `freqs` 的 `abnormal` 首条 `h=freqs(b,[1 0 0],w);` **整条移入 `boundary` 末位**（用例文本一字未改）；`abnormal` 仅留 `h=freqs(b,a,-1);`；新增 1 条 `note` 写清理由与 id 映射。**`tol=1e-10`、`compare=["h"]`、`matlab:true` 均未改** | 移位前该条在 abnormal 桶最高只能判 **WARN**（`toolbox_compare.mjs:608-618` 的 `if (tl.ok) verdict="WARN"`；baseline 实证 `toolbox-report.2026-12-07-baseline.md:4762`）→ 移位后 `freqs` **7/7 PASS**，该条现为 `freqs-boundary-6`，实测 `max_abs=2.848e-14 max_rel=1.422e-16`（tol 1e-10） |
| `tests/toolbox_cases/optimization.json` | `E5F98B16…B0E03FB2`（7,614） → **`1AA63E25…A8FEB364`**（9,627） | `particleswarm` 的 `boundary` 首条（`particleswarm-boundary-4`）与 `simulannealbnd` 的 `abnormal` 首条（`simulannealbnd-abnormal-7`）**在用例内各加一个 `rng(1); ` 前缀**；两函数各新增 1 条 `note`。**用例条数、顺序、`tol=1e-2`、`compare`、`matlab:false` 全部未改**（注：9,193→9,627 的差值只是 `simulannealbnd` 那条 `note` 的文字修正——补记"空 x0 三态行为"，`note` 不参与执行，实跑证据取自同版本用例文本） | 两组仍 **6 SKIP + 2 abnormal PASS**（`matlab:false` 未动，SKIP 的真实含义是"未校验"）；被种子的 `particleswarm-boundary-4` 三跑逐位相同：`x=1.0001473359653925`、`fval=2.1707886698144191e-08` |

**id 位移必须记账（`seq` 跨 kind 累加）**：`freqs-abnormal-6` **→ `freqs-boundary-6`**（旧 id 不复存在）。`freqs-boundary-4/5` 与 `freqs-abnormal-7` 的 id **未变**——这正是选 boundary 而不是 normal 的原因之一（放 normal 会把两条 boundary 整体挤后一位）。`particleswarm`/`simulannealbnd` 的 16 条 id **全部未变**（只改了用例文本）。

**三跑一致**（当前冻结 exe `tensorlab-k44-e274fd2d-20261207-112909.exe`，`--only-fn freqs,particleswarm,simulannealbnd`，三次独立进程）：3 次均为 `11 passed / 1 failed / 0 timeout / 0 crash / 0 warn / 0 known / 11 skipped`，关键用例的 `verdict`/`detail`/`tl.vars` 逐位相同。

> **[已被紧邻下方 15:0x「复核更正」段作废：正文一字未删，保留作历史取证]** **⚠ 本轮实跑另暴露 1 条 FAIL，与本次变更无关但必须记账**：`simulannealbnd-boundary-4`（`fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);`）→ TensorLab 报 `Not enough input arguments.`。**最小复现**：`clear; fun=@(x) (x-1)^2; [x,fval]=simulannealbnd(fun,0);` 必错；同一形态换成 `particleswarm(fun,1)` 正常；在 `clear` 与 `fun=…` 之间插入一句 `rng(1);` 即恢复正常。**该用例本次一字未改**（baseline 时被 K2「Slicing only supported on tensors」遮住，记成 KNOWN）。已上报 Leader 另开单，不在本单修复范围。**但这条 FAIL 随上下文变化，不是"永远错"**：同一条 x0=0 调用放在没有前置 `clear;` 的脚本里能正常返回 `x=1.4997650899698978`；只有 runner 那种「`clear;` 之后第一条语句」的形态才必错。同一函数在 `x0=[]` 下更极端——三种上下文三种结果（不报错返回 `x=[]` ／ 报 `Not enough input arguments.` ／ 报 broadcast `0 vs N` 且 N 随随机流变），详见 `docs/review/2026-12-07-cases-seed-and-move.md` §5.1。**结论：这类 PASS/FAIL 由工作区状态决定，不构成与 MATLAB 对齐的证据。**

> **⚠ 复核更正（2026-12-07 15:0x，`TL-GAP-REG-GLOBALOPT`，本人自纠）**：上句「**最小复现**：`clear; …` 必错；同一形态换成 `particleswarm(fun,1)` 正常」**说得过头，现按实测更正**——把同一调用换脚本形态即不再成立：①一份 6 条 case 的矩阵脚本里，同样的「`clear;` 起块」调用**6/6 全部返回正常值**（`A_OK fval=7.2220899078725619e-7` … `F_OK numel=0 fval=0`）；②反过来把 `particleswarm(fun,1)` 放进「块前一句 `fprintf` + 块内 `clear;`」或「warm-up 块后不 `clear`」两种形态，**各 3/3 都报 `Not enough input arguments.`**（原先"换成 particleswarm 就正常"只对 `c11.m` 那一种形态成立）。⇒ **正确口径：现象是「结果由脚本形态/工作区状态决定」，未能归因到单一语句，不声称可最小复现。** runner 内 3/3 FAIL 是**可复现的观测**，但**不能据此推断触发条件**；归因归 `TL-TRIAGE-SIMULANNEAL`（runtime）。证据：`docs/review/2026-12-07-globalopt-v20-evidence/`（`tl_simulanneal_context_matrix.txt`、`tl_particleswarm_fval_selfcheck.txt`、`tl_particleswarm_fval_selfcheck_warmctx.txt`、`tl_recheck_c11_e1.txt`）；登记 `docs/gaps.md` K56，说明 `docs/review/2026-12-07-globalopt-v20-register.md` §5。

> **⚠ 另一条必须记账的口径事实**：`particleswarm` / `simulannealbnd` 的 `matlab:false` **不是"MATLAB 没有对应实现"**——本机 MATLAB R2026a 装有 Global Optimization Toolbox 26.1，`exist('particleswarm')=2`、`exist('simulannealbnd')=2`（实测）。真实原因是**算法不同 + 输出形状不同**（本实现 `x=gbest'` 返回列向量，MATLAB 返回行向量）。是否改成 `matlab:true` 属改判定口径，须用户批，本轮不动。

---

### 6.8 2026-12-07 18:4x：**runner 加 `matlab:false` 短路**（用户裁决 A ⇒ `TL-RUNNER-MATLABFALSE-SKIP`；**尺子 sha 变更登记**）

> **本节是这次尺子变更的唯一权威登记**。凡引用 `tests/toolbox_compare.mjs` 的 sha/行号，以本节为准；
> `docs/review/2026-12-07-*` 里出现的旧 sha **都是历史记录，不逐条改写**（改写历史比数字过时更糟），只在其文首加 superseded 注记。

**三元组（旧 → 新；跨版本只比 `bytes + sha256`，行数为 `ReadAllLines` 口径 B）**

| 项 | 旧（**已过期**） | 新（**现行**） |
|---|---|---|
| 路径 | `tests/toolbox_compare.mjs` | 同（未改路径） |
| SHA-256 | **`DDE14800DEB2D4A6F6C0BCC6C8AE61AB233189295045D672164B9A52759775E8`**（引用写作 `DDE14800…9775E8`） | **`97640FDA208B8F3C4CB9941DB77EBD8498D37121F74D87E9B3943BC594ED41B1`** |
| 字节 | 旧值本节不登记（跨版本只比 bytes+sha256，旧字节已无对比意义） | **51,451 B** |
| 行数 | 同上不登记（历史文档里的 `948` 是当日某时点值，**不作本次对比**） | **964（口径 B）** |
| 行尾 / BOM / 末字节 | — | LF=964 / CRLF=0 / 无 BOM / 末字节 `0x0A` |
| mtime | — | 2026-12-07 18:42:01 |

**变更原因与依据**：用户裁决 **A**（2026-12-07 18:37 —— `matlab:false` **应豁免** TL 报错判定，以用例 note 口径为准；裁决原文与后果见 `docs/testing/gates-semantics.md §11.4`「用户裁决（2026-12-07 18:37）= A」块）。实施单 **`TL-RUNNER-MATLABFALSE-SKIP`（toolbox-lead）**，实现方式＝在 `!tl.ok` 之前加 `matlab:false` 短路 ⇒ SKIP。

**改动位置实测（2026-12-07 18:5x 本组独立复核：只读源码，未跑 runner、未碰 `target`）**

| 分支 | 旧行号 | **新行号** | 代码事实 |
|---|---:|---:|---|
| abnormal 桶 | `:713` | **`:713`（未动）** | `} else if (c.kind === "abnormal") {` |
| **新增短路** | —（无） | **`:736`** | `} else if (!tl.ok && !c.matlab) {` ⇒ `:737 verdict = "SKIP"` |
| `!tl.ok`（TL 报错判 FAIL/WARN） | `:724` | **`:740`** | `} else if (!tl.ok) {` |
| 原 SKIP 分支 | `:732` | **`:748`** | `} else if (noMatlab \|\| !c.matlab) {` ⇒ `:749 verdict = "SKIP"` |

**硬闸判定（复跑剧本 `frozen-rerun-runbook.md §1` 第 10 项）**：判据是**结构性的**——「`matlab:false ⇒ SKIP` 那段的行号 **必须小于** 只写 `!tl.ok` 的那一段行号」。
- 修复前：`!tl.ok` `:724` < SKIP `:732` ⇒ **不满足**（`matlab:false` 报错先被判 FAIL）。
- 修复后：短路 `:736` < `!tl.ok` `:740` ⇒ **闸已满足**。
- 为什么不写死数字：**toolbox 再改 runner，行号一定漂移**；判据永远是"短路在 `!tl.ok` 之前"。

**转桶实测（Leader 2026-12-07 18:5x 提供；本登记**不复核**，因构建窗口内不得跑 runner/不得对 `target` 取指纹）**
子集 = 12 个 `matlab:false` 函数，共 **88 条**：

| 修后 | PASS | FAIL | WARN | KNOWN | KNOWN-CASE | SKIP | TIMEOUT | CRASH | 合计 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 条数 | 18 | **0** | 6 | 0 | 0 | **64** | 0 | 0 | **88 = 分母** ✅ |

before/after：**FAIL `1 → 0`、SKIP `63 → 64`** ⇒ **实际转桶 1 条**。

> **口径警告（必须连读，否则必被读成"修好了 64 个"）**：任务标题里的「**64 条应由 FAIL 转 SKIP**」是
> **静态暴露面上界**（12 个函数 × 64 条 normal+boundary 的**全部候选**，见 `gates-semantics.md §11.3`），
> **不是实测转桶数**。实测**只有 1 条**真的从 FAIL 转成 SKIP，其余候选本来就是 SKIP 或落在别的桶。**上界 ≠ 实测。**
>
> 且 `SKIP = 未校验` ⇒ 该子集**不得因 `FAIL = 0` 被读成通过**：通过条件是 `PASS ≥ 1 且 SKIP = 0 且 INC = 0`，
> 而本子集 `SKIP = 64` ⇒ **该子集本身不构成"通过"结论**，只能说"没有 FAIL"。

**防回归（结构判据，不写死行号；改 runner 后必跑）**

```powershell
Select-String -Path tests\toolbox_compare.mjs -Pattern '!tl\.ok|!c\.matlab' | Select-Object LineNumber,Line
# 判据：出现「!tl.ok && !c.matlab」（短路）的那一行，行号必须小于只写「!tl.ok」的那一行
```

**引用点清单（本次 grep 命中的旧 sha / 旧行号位置，一律按本节读）**

| 位置 | 旧内容 | 处理 |
|---|---|---|
| `docs/testing/toolbox-testing-guide.md:46` | 勘误里写「现行 runner（sha `DDE14800`）abnormal 在 `:713-717`」 | 就地追加「旧 sha 已过期」标注（abnormal 桶行号 `:713` **本次未变**） |
| `docs/testing/toolbox-testing-guide.md:60` | 引用规则示例 `DDE14800:721` | 示例改为现行 sha + 结构判据 |
| `docs/testing/gates-semantics.md §11.1` | 代码摘录用 `:724/:732` | §11.1 后**追加**「行号漂移登记」，原文不动 |
| `docs/testing/frozen-rerun-runbook.md §1 第 10 项` | 写「现盘 :724 早于 :732 ⇒ 必不通过」 | 就地改为「闸已满足（736<740）」 |
| `docs/gaps.md:154-155`（K57/K58） | 引 `:627-629`、`:713-717`、旧 sha | K 附 追加 `K-RUNNER-SHA` 行指向本节 |
| `docs/review/2026-12-07-runner-known-case.md`、`docs/review/2026-12-07-convn-abnormal6.md` | 正文含旧 sha | 文首加 superseded 注记（**历史记录不改写**） |
| `docs/review/2026-12-07-ruling-A-matlabfalse-skip.md` | 已自带「已过期」表述 | 无需改动 |

## 7. exe 身份硬规矩（2026-12-07 12:5x 追加；事故驱动，**只增不改**）

> 背景：同一轮内已经出现 **3 种树状态的 exe**（`E274FD2D` 超集 / `0E5302F8` 为 `cargo test` 产物 / runtime 即将再产一颗），
> 且目录里已有 **同尺寸异 SHA** 的先例。**光靠"字节数"和"文件名里的短 SHA"都不足以自证身份**，必须立规矩。

### 7.1 规矩一：判别 exe 一律用 SHA-256，禁止用字节数/文件名短 SHA

| 禁止的判别方式 | 反例（实测） |
|---|---|
| 用**字节数**判别 | `target\artifacts\` 中 `tensorlab-598a62a1-…034740.exe` 与 `tensorlab-k2done-cfc6235d-…063819.exe` **同为 181,056,000 B**，SHA 不同 ⇒ 同尺寸 ≠ 同一颗 |
| 用**文件名里的短 SHA** 判别 | 文件名是**人写的标签**，与内容一致性没有任何机制保证（重建/改名/复制都可能错位）；只有 `Get-FileHash` 的 64 位全值才算身份 |

> **正确做法**：`(Get-FileHash <path> -Algorithm SHA256).Hash`，并与台账 `docs/testing/exe-ledger.md` 第 1 列逐字符比对。

### 7.2 规矩二：同一轮出现多颗 exe 时，每颗都要有「三元组」，缺一即不可作为证据承载物

**三元组** = **产出方** + **产出命令** + **树状态（含哪些补丁、哪些"未验证"）**。

- 缺任一项 ⇒ 这颗 exe **不能被任何结论引用**（包括"我跑过它是绿的"这种口头引用）。
- 记录位置：**`docs/testing/exe-ledger.md`**（同样只追加、不覆盖）；本文件只记规矩，不记逐颗清单，避免两处不一致。
- **谁的构建谁固化**：门禁方（platform）**不得**代替构建方往 `target\artifacts\` 复制二进制 —— 否则"哪颗对应哪棵树"的账必然乱。
  门禁方发现该固化的没固化，**只报给 Leader，不代劳**。
- 门禁强制：`gates.ps1 -Stage asserts -Exe <path>` 会查台账；**查不到该 SHA 或树状态未登记 ⇒ 判 INCONCLUSIVE（rc=3）**，不静默放行。

### 7.3 与 §6.x 的关系

§6.2 记的是**用例文件**的冻结与变更（旧→新 SHA、mtime、批准人、before→after 计数）；
本节记的是**二进制**的身份与树状态。两者都遵循**只追加、不覆盖**：**覆盖旧行等于毁证据**。

### 7.4 规矩三：面向用户或脚本的「可粘块」里，路径必须指向**不可变对象**（2026-12-07 13:22 Leader 定）

> 出处：app-ide 的人工验证清单**正文写对了**要用固化副本，但**摘要块**与 **cmd 分支**两处写的仍是 `target\debug\tensorlab.exe` ——
> 而 runtime 的 build 随时覆盖它。**后果不是"未验证"，是"验证了一个错对象"**。

| 禁止出现在可粘块里 | 必须替换为 |
|---|---|
| `target\debug\tensorlab.exe`（活体，会被构建覆盖） | `target\artifacts\tensorlab-<标签>-<短SHA>-<时间戳>.exe`（固化副本） |
| `target\debug\...` 下任何产物（`deps\`、增量、中间文件） | 对应的 `target\artifacts\` 固化副本，或 `docs/` 下已归档的证据文件 |
| `target\toolbox-tests\results.json`、`docs/testing/toolbox-report.md`（每轮被 runner 覆盖） | 先归档到 `docs/review/<日期>-<主题>/` 再引用 |

- **"可粘块"的判定很宽**：正文代码块、命令块、给用户的"复制这段跑一下"、脚本里的默认 `-Exe`、摘要/清单里的路径，**都算**。
- **自检方法**：把这些块单独摘出来 grep 一遍 `target\\debug`，出现即视为不合格（**正文正确不能豁免块内错误**）。
- 这条与 §7.2 的三元组是同一件事的两面：**账要说清"哪颗 exe 对应哪棵树"，可粘块就不能指向会变的东西**。
