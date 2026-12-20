
## 10 跟踪状态订正 · `PRE` 三档权威性 · `image.json` vs `images.json`（2026-12-11T05:0x，响应 team-leader 05:07:35 二/三/四）

### 10.1 订正 §9.2 第 6 条（原句保留，以本条为准）

- **原句（§9.2-6）**：`git status --porcelain` = ` M image.json` / `?? lang.json`（**未提交**，可被 `git checkout --` 静默抹掉）。
- **订正**：`lang.json` 是 **`??` 未跟踪**，`git checkout --` **抹不掉它**；上句把两种威胁混成一种。正确形态：
  - `image.json` — **已跟踪**（` M`），威胁 = `git checkout -- <path>` / `git reset --hard`（**会**静默抹掉改动）。
  - `lang.json` — **未跟踪**（`??`），威胁 = `git clean -fd` / 手工误删（`checkout --` 无效）。
  - `tools\analysis\parity_case_dedup.cjs` — **未跟踪**（`??`），威胁同 `lang.json`。
- **现采（2026-12-11T05:0x）**：`git status --porcelain -- tests/toolbox_cases/image.json tests/toolbox_cases/lang.json` 输出 ` M tests/toolbox_cases/image.json` 与 `?? tests/toolbox_cases/lang.json`；工作区还有 ` M control/image/optimization/signal/stats.json` 5 个跟踪件与 26 个其它未跟踪 json。

### 10.2 `PRE` 三档权威性（R19-b 第三档：未跟踪件**没有** blob 权威基）

| 备份件 | bytes | sha256 | mtime（拷贝保留源 mtime） | **权威基** |
|---|---|---|---|---|
| `image.json.PRE` | 14,539 | `E47A5B5B…10ED364C` | 2026-12-11T04:48:23.721（= git 导出时刻） | **有**：git blob `HEAD:tests/toolbox_cases/image.json`，**SHA-1 `6508f7c3ba7931a07c12aabb023e4aabe0e6e60f`**，`HEAD=64ac33b3…` |
| `lang.json.PRE` | 6,314 | `E7CD03D5…302CCEFE` | 2026-11-22T16:16:56.529 | **无**（源文件未跟踪）⇒ 只能算**自留副本** |
| `parity_case_dedup.cjs.PRE` | 2,464 | `BC50D240…1C110A6B` | 2026-12-08T19:44:30.448 | **无**（同上）⇒ 自留副本 |

**自留副本的来源（现采）**：源 = `%TEMP%\tensorlab-pre-20261211\`（本机解析为 8.3 短名 `f:\软件开发\UAVWAL~1\TMP_US~1\tensorlab-pre-20261211`），`lang.json.orig` 6,314 B / `E7CD03D5…302CCEFE`、`parity_case_dedup.cjs.orig` 2,464 B / `BC50D240…1C110A6B` —— 与两份 `.PRE` **同名同比同 sha**（复制不改变内容）。`ruler-backup\` 的 `.PRE` 是在 05:0x 由上述 `.orig` 再拷而来；`Copy-Item` **保留源 mtime**，故表内 mtime 是**源文件最后写入时刻**，不是拷贝时刻。

**「拷贝发生在编辑之前」的证据（不靠 mtime，靠可逆性）**：

| 件 | 差分口径（`git diff --no-index --numstat`，现采） | 语义 |
|---|---|---|
| `lang.json` | `4 增 / 2 删` | 4 条新增行 = 1 条新用例串 + `note_追加_2026-12-11T04:50` 键（跨 3 行）；2 条「删除」实为**原末位行补逗号**后位置变化（`lastwarn('')…` 用例行、原 `note` 键）⇒ 内容删除 **0** |
| `parity_case_dedup.cjs` | `1 增 / 0 删` | 纯插入 1 行注释订正 ⇒ 内容删除 **0** |
| `image.json` | `11 增 / 4 删` | 6 条新用例串 + `note` 4 行 + 3 处末位补逗号 ⇒ 内容删除 **0** |

⇒ **三件的 `PRE` 都能由「现值删掉我的插入」逐字节还原**（04:5x 已各做过一次 `EQUALS_PRE=True`），**这**才是自留副本的效力来源；mtime 只作旁证。⇒ 未跟踪件的结论句固定为：「**自留副本，无 blob 权威基；效力来自删除法可逆证明**」。

### 10.3 `image.json` vs `images.json`（名字只差一个 `s`，显式声明）

- **两文件不同**：`image.json`（**已跟踪**，**28** 个函数，`imnoise` 命中 **15** 次）与 `images.json`（**未跟踪**，**8** 个函数，`imnoise` 命中 **0** 次）并存。
- **`imnoise` 仅出现在 `image.json`**；`images.json` 无 `imnoise`。⇒ 本报告的 imnoise 全部结论、6 格清单、9 格 SKIP 计数**只对应 `image.json`**。
- 当前**无重复计数**；但凡按名字模糊匹配（`image*`）做统计，会同时吃进这两个文件 ⇒ 纪律：统计须用**精确文件名**，不得用通配。

### 10.4 32 个格表文件的跟踪状态（现采 `git ls-files --error-unmatch`）

**5 跟踪**：`control.json`、`image.json`、`optimization.json`、`signal.json`、`stats.json`。
**27 未跟踪**：`audiovideo`、`configtools`、`datafun`、`datatypes`、`elfun`、`elmat`、`funfun`、`general`、`graphics`、`images`、`images_nongraphics`、`indexing`、`io`、`iofun`、`lang`、`matfun`、`mathvalidator`、`matlab_im`、`matlab_sci`、`numerics`、`ops`、`oss`、`polyfun`、`sparfun`、`specfun`、`strfun`、`timefun`（均 `.json`）。

⇒ 分母 `32 = 5 + 27`；「仅 5 个入库」必须以 **32** 为分母写，不得以 33 为分母（见 `gates-semantics.md` §17）。
