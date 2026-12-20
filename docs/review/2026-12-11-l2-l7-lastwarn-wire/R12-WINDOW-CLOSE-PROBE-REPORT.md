# R12 窗关后探针报告（**STOP 命中 2 处**，两条都是我自己代码里的缺陷）

- 时间：2026-12-11 06:37–06:42；窗口 `TL_BUILD_LASTWARN` 已于 06:35:59 关闭。
- 关窗三行齐（原文）：
  - `    Finished \`dev\` profile [unoptimized + debuginfo] target(s) in 49m 46s`
  - `EXIT=0 `
  - `==== END 2026/12/11 周五  6:35:59.46 ====`
- 关窗后等待 ≥4 s 再采，**只采一次**：
  `TARGET_TRIPLE|BYTES=180812800|SHA256=B68AA42703101936808949E2143D5D64B30746312ED30D7EDCE4B5427C1EC08A|MTIME=2026-12-11 06:35:48.521|SAMPLED_AT=06:37:53.386`
  （与 Leader 独立采样的 180,812,800 / `B68AA427…` / 06:35:48.521 逐项一致）
- 窗后改动 `.rs` 数 = **0**（cut 05:46:10，扫 `runmat-runtime\src` 递归）。
- 落盘：`F:\tl_tmp\lastwarn\post-window-target-triple.txt`（231 B）＋ `F:\tl_tmp\lastwarn\probe\`（5 脚本 × out/err）。

---

## 1 通过项（4 条，给原文）

### 1.1 `REPORT_WARNINGS_UNCHANGED` = **PASS（sha 逐字节相同）**

基线 `report-warnings-baseline.txt` 127 B / `221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41`。
现采 `report_warnings_probe.err.txt` 中匹配 `^Warning: ` 的行 = **2 行**：

```
Warning: display-msg-one
Warning: promoted-msg-three
```

按基线同一派生规则重建（`KIND|report-warnings-set` + `SOURCE|stderr lines matching ^Warning: ` + `COUNT|2` + 两行 `CELL|i|<text>`，**CRLF**）：
**127 B / `221ef58b5545de38681c9b1f98c6e32d5d0730bc93444cf076c9ccebb1adca41` = 基线逐字节相同**。
（附带自我修正：我最初拿 probe 的 **stdout** 165 B 去比基线 127 B，那是**比错了对象**——基线是**派生件**不是原始 stdout。这正是 `L05-expected.tsv` 里 `RULE_BYTES_SAME/RULE_BYTES_DIFF` 警告的那类误判。）

### 1.2 `P7_NOT_RECORDED` = **PASS**

```
OUT|P7|THROW|id=MyPkg:e1
OUT|P7|QUERY|id=[]|state=[none]
```

`state=none` ⇒ 提升为 error 的警告**没有**进入记录，与 R2026a S4（`msg=[] id=[]`）一致。这条是「条件写反」唯一会露头的地方，它没露。

### 1.3 A1/A2：EXIT=1 + identifier 保持不变，MSGLINE 按预登记**发生了变化**（如实报）

| 格 | 改前 MSGLINE | 改后 MSGLINE | 变化 |
|---|---|---|---|
| A1 | 69 B / `5BB7353F…B4138`，`Error (line 1): semantic function lastwarn expected 2 outputs, got 3` | **52 B / `8e482484cf4a6aa67e91bb29f9eb0f0d9b1a14680fe0e30a9a4e4c86a577302f`**，`Error (line 1): lastwarn: too many output arguments` | ✓ 预登记允许 |
| A2 | 68 B / `648D9BBD…6ADEE`，`… expected 1 inputs, got 3` | **51 B / `9a2022bec7d54b9a970d5537148248f83a65953945b4ec8ddf9ee012b18a1f99`**，`Error (line 1): lastwarn: too many input arguments` | ✓ 预登记允许 |

两格 `EXIT=1`，identifier 仍为 `RunMat:TooManyOutputs` / `RunMat:TooManyInputs`（探针内 `OUT|A1|ERR|id=…` 与独立脚本 stderr 双证）。

### 1.4 MSGLINE 变化集合恰为 `{A1, A2}`

`N1/N2/N3/B1/B2` 均未抛错（见下节数值），无文案面变化 ⇒ §4.1 第 2 条成立。

---

## 2 **STOP 命中 #1：L05 五格值翻转**（`numel('')` / `isempty('')` / `class` 三件全错）

| 格 | 代码要点 | 期望 | **实测** | 判定 |
|---|---|---|---|---|
| N1 | `y=[numel(lastwarn()) isempty(lastwarn())]` | `[0 1]` | **`y1=1 y2=0`** | ✗ 翻转 |
| N2 | `y=[numel(m) numel(id)]` | `[0 0]` | **`y1=1 y2=1`** | ✗ 翻转 |
| N3 | `y=[numel(o) strcmp(class(o),'char')]` | `[0 1]` | **`y1=1 y2=0`** | ✗ 翻转（class 不是 char） |
| B1 | `warning('x:probe','x')` 后清空再读 | `[0 1]` | **`y1=1 y2=0`** | ✗ 翻转 |
| B2 | `y=[isempty(m) isempty(id)]` | `[1 1]` | **`y1=0 y2=0`** | ✗ 翻转 |
| A1/A2 | —— | THROW | THROW（id 正确） | ✓ |

**根因（已定位，在我自己的文件里）**：`lastwarn.rs:203-207` 返回
`Value::String(previous_message)` / `Value::OutputList(vec![Value::String(m), Value::String(id)])`。
`Value::String` 在 TL 里是 **1×1 string**：`numel` = 1、`isempty` = false、`class` = `string`。
`L05-expected.tsv` 的 `RISK` 栏对 N3 已预警过这句：「builtin returns `Value::String` - class must still report char, otherwise this cell flips」——**它确实翻了**。

⇒ 修法：输出改为 **char 行向量**（空记录时是 `1×0` 空 char），不用 `Value::String`。这才是 R2026a 的 `class(lastwarn(''))=='char'` / `numel==0` / `isempty==true`。

---

## 3 **STOP 命中 #2：P1 记录对「字段顺序颠倒」（P1/P6 错、P4 对）**

```
OUT|P1|msg_len=1|msg=[MyPkg:s1]|id_len=1|id=[suppressed msg]      ← 期望 msg=[suppressed msg] id=[MyPkg:s1]
OUT|P4|msg=[set by user]|id=[Set:Id]                              ← 正确
OUT|P6|msg=[D:one]|id=[displayed msg]                             ← 同样颠倒
```

**根因（已定位，逐行证据）**：两处新 helper 的元组顺序与被记录方的元组顺序**不一致**：

- `warning.rs:353-357` 文档与实现：`last_warning: (identifier, message)`
  ```rust
  /// Snapshot of the recorded last warning (identifier, message).
  pub(crate) fn last_warning_snapshot() -> Option<(String, String)> { with_manager(|mgr| mgr.last_warning.clone()) }
  ```
- `warning.rs:1115-1117` 写入方同序：
  ```rust
  fn record_last(&mut self, identifier: &str, message: &str) {
      self.last_warning = Some((identifier.to_string(), message.to_string()));
  }
  ```
- 我的 `lastwarn.rs:200` 却按 `(message, identifier)` 解包：
  ```rust
  let (previous_message, previous_identifier) = previous.unwrap_or_default();
  ```

为什么 P4 反而"对"：P4 走 `replace_last_warning(Some((message, identifier)))`（`lastwarn.rs:196`），**写进去和读出来用的是同一个错序**，两错相抵 ⇒ 看起来正确。而 `record_last`（warning 管线）按文档序写 `(identifier, message)`，与我读的序相反 ⇒ 只有**被记录**的路径（P1 抑制态、P6 显示态）露馅。
**这是一个"自洽陷阱"：只测 P4 会判通过。**

⇒ 修法：`lastwarn.rs` 统一按 `(identifier, message)`（与 `warning.rs` 文档序一致）：`:196` 写 `Some((identifier, message))`，`:200` 解包 `let (previous_identifier, previous_message)`。
**`warning.rs` 一律不动**（记录条件 `:503-505`、`record_last`、`push` 两臂都不动）。

### 3.1 P1 的第二个观察（独立缺陷，非我引入）

`msg_len=1` 而 `msg=[MyPkg:s1]` 是 8 字符 ⇒ **`numel` 对任何 char 都返回 1**（§2 同一根因的表现）。
所以 `L05-expected.tsv` 期望的 `msg_len=14` / `id_len=8` 在修好 char 之前**根本不可能命中**——判别式要同时依赖「换成 char」才成立。

### 3.2 P2/P3 的同源症状（尚未列为格，但已可见）

- `P2|msg=[onlymsg]|id_len=1`：单参设置后 id 应为空（`numel=0`），实测 `1`；
- `P3|prev=[kept msg]|after_msg_len=1|after_id_len=1`：清空后两者都应为 0，实测都 `1`。
⇒ 都指向 §2 的 char 建模问题，不额外立缺陷。

---

## 4 结论

- `P7_NOT_RECORDED` ✓、`REPORT_WARNINGS_UNCHANGED` ✓（sha 逐字节）、A1/A2 identifier & EXIT ✓、MSGLINE 变化集合 = `{A1,A2}` ✓。
- **`P1_RECORDED` ✗（字段颠倒）**、**L05 五格值翻转 ✗** ⇒ 按 `L05-ATTRIBUTION-SET.md §5` 两条 STOP 规则**命中，本单不得收口为完成**。
- 两处缺陷**全部落在我新建的 `lastwarn.rs` 内**（2 个位置：`:196`/`:200` 元组序；`:203-207` 返回类型），`warning.rs` 一行不用改。
- 需要**新窗号**才能修（禁止自行开窗）：修完需重跑本文件的全部 5 个探针，判据 = P1 逐字命中 `msg_len=14|msg=[suppressed msg]|id_len=8|id=[MyPkg:s1]`、五格回 `[0 1]/[0 0]/[0 1]/[0 1]/[1 1]`、P7 与 report-warnings sha 不倒退。
