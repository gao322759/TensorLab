
## 9 `PRE` 的定义、行口径与一次自曝（2026-12-11T05:0x，响应 team-leader 05:05:30 三/四/五）

### 9.1 `PRE` 到底是什么（硬定义）

| 项 | 值 |
|---|---|
| 身份 | **git blob**：`HEAD:tests/toolbox_cases/image.json`（**不是**任何时刻的重建） |
| blob SHA-1 | **`6508f7c3ba7931a07c12aabb023e4aabe0e6e60f`**（`git rev-parse HEAD:tests/toolbox_cases/image.json`；`git cat-file -s` = **14,539**，与文件 bytes 相符） |
| 工作区 SHA-256 | `E47A5B5B1F7A1C1DC19D3E3D6A7B2F738EF1B1C382BA42B466F82B6210ED364C`（14,539 B / LF 624 / CR 0 / BARE_LF 624 / LONE_CR 0 / 无 BOM） |
| HEAD commit | `64ac33b3f17c0303f08e7453eaf1ce3f78e83131`（2026-12-03 15:33:41 +0000） |
| 导出方式 | `cmd /c "\"<git>\" -C . show HEAD:tests/toolbox_cases/image.json > %TEMP%\image_head.json"` —— **cmd 重定向**，非 PowerShell 管道（PS 管道会按控制台编码损坏中文） |
| 复验（2026-12-11T05:0x 现采） | 重新 `git show` 出 14,539 B / sha256 `E47A5B5B…0ED364C`，与 `ruler-backup\image.json.PRE` **逐字节相等**（`SequenceEqual=True`） |

**R19-b 声明**：blob **SHA-1** `6508f7c3…` 与工作区 **SHA-256** `E47A5B5B…` 是**两个档位，不可换算、不可互相校验**；本节并列只为标明「同一份内容的两把尺」。

### 9.2 「工作区当时是否还有别的未提交改动」——能否用 PRE 做差分，论证如下

1. 我的编辑是**纯插入**：脚本读出树文件字节 → 在锚点后插入 6 条用例串 + 1 行 `note` → 写回。除插入外**未做任何替换**。
2. 因此「编辑后树文件」= 「编辑前树文件」+ 这 7 行。
3. `POST − PRE` 的实际差集**只有**这 7 行（见 9.3），删除数为 0。
4. 由 2 + 3：**编辑前树文件 == PRE**；又由 9.1「PRE 与 HEAD blob 逐字节相等」⇒ **编辑前树文件 == HEAD**。
   ⇒ **`ADDED=6` 不是巧合**，`PRE/POST 差分派生` 这句话成立。
5. 该文件此后未再被改动：`ruler-backup\image.json.POST`（05:0x 采）与现态 sha256 同为 `D9587005…9AD915A7`。
6. 现状 `git status --porcelain -- tests/toolbox_cases/image.json tests/toolbox_cases/lang.json` = ` M tests/toolbox_cases/image.json` / `?? tests/toolbox_cases/lang.json`（**未提交**，可被 `git checkout --` 静默抹掉）。

### 9.3 行口径（把 `+7` 与 `+6` 的差说清）

`PRE_LINES = 624` / `POST_LINES = 631` / `DELTA = +7`。

- **`+7 行 = 6 条新用例格 + 1 行新增 `note``**。`note` 在 PRE 里**根本不存在**，故它占的那 1 行不是"格"。
- 三条「看似删除」的行全是**数组末位加逗号**导致的形态变化（`speckle,0.1`、`salt & pepper,1`、`imnoise([],'gaussian')` 从末位被挤走）⇒ **内容删除数 `REMOVED=0`**。
- 口径提醒：**「行数 +7」不等于「格数 +6」**，两者混用会让后来人以为多了一格、或以为 `note` 是改写而来。

### 9.4 自曝：一次 `BARE_LF=7` 的先坏后修（坑 99 正例）

`gaps.md` K80 订正行**第一版**插入时，我只把锚点与插入块之间接成 `\r\n`，**插入块内部仍是 LF** ⇒ 后态 `LF 1,044 / CR 1,037 / BARE_LF 7`。
- 我**没有**用 `LF − CR` 反推（那会得到 7 并"看起来对"，但坑 99 说该捷径只漏不误），而是**独立计数 `BARE_LF` 抓到 7**。
- 处置：从 `gaps.md.PRE` 整件还原 → 插入块先规范化成 CRLF → 重做；后态 `LF 1,044 / CR 1,044 / BARE_LF 0 / LONE_CR 0`，`EQUALS_PRE=True`。
- 沉淀：**插入式改动必须在脚本内做 EOL 规范化**，且后态必须核对 `BARE_LF` 与 `LONE_CR` 两个值，不能只看 `LF/CR` 相等。

### 9.5 与坑 96 的关系（`52 + 56` 那次错）

`52 + 56 = 108` 也成立 ⇒ **总数一直对、拆分一直错**。错因是在**两个不相交集合**（显式 `matlab:false` 的 94 与 graphics 的 56）上做减法（`94 − 42`），把 abnormal 侧的 26 按 42 扣掉。这与「坑 96 族」同形：**用总数相等掩盖集合错位**。凡拆分数，必须给**逐集合加总**（68 = 5+5+5+9+5+6+6+6+6+5+5+5），不许给差。
