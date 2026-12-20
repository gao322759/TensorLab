# X1–X4 独立复核报告（L5 字段赋值自动创建真值）

- 复核人：toolbox-lead（非当事人；runtime 为当事人，其输出我在**自己的结论全部落盘之后**才读）
- 时刻：2026-12-11 07:34–07:41；只在 `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch` 下执行，**未动任何 `.rs`、未跑 cargo、未碰 target、未碰 16108/20428**
- 目录：`docs\review\2026-12-11-l5-field-assign-autocreate\raw\`（新文件名 `xchk_*`；runtime 的 `fb2_ml.out.bin` / `fb3_ml.out.bin` 未被写入，见 §4）

---

## 1 交付物（4 脚本 + 4 输出 + 3 驱动，各七元）

| 文件 | BYTES | SHA256 | LF | CR | BOM | MTIME |
|---|---|---|---|---|---|---|
| `xchk_t1.m` | 655 | `A7ECC95F7737AA612CFEAAFE7C526B8DFA3AAEA27867BCEAF27913B068AB73A8` | 12 | 0 | 0 | 07:34:08.1591731 |
| `xchk_t1.out.bin` | 230 | `3D5CF43E065770F6AEFED8C8BA0D9EC904BC9DE61363087126B5535B274B63C1` | 7 | 7 | 0 | 07:35:27.8137801 |
| `xchk_t1.err.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 | 0 | 0 | 07:35:17.1700332 |
| `xchk_t2.m` | 749 | `D6897D4D4A0EF81CD083D35B463AE8D5BFE36D7AA6E02907E1A08EDEB27847D4` | 13 | 0 | 0 | 07:34:13.3563665 |
| `xchk_t2.out.bin` | 272 | `AE79A4F88FFE6557C91548C396EC4B32CBD839E93F1CD9D2EE668696D7B2A744` | 8 | 8 | 0 | 07:35:40.9914655 |
| `xchk_t2.err.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 | 0 | 0 | 07:35:31.9473583 |
| `xchk_t3.m` | 1300 | `BBC9ADD5FC4235F7A3EC5B45B659CD93856D77F4D8836BF5597EDE299AEBF7A4` | 43 | 0 | 0 | 07:38:32.6042424 |
| `xchk_t3.out.bin` | 465 | `53ABEC83612F66E0FD7D755D3F9A42EAB7F0F6D6EF1BB8267A23F19869AD3C55` | 7 | 7 | 0 | 07:39:05.6762303 |
| `xchk_t3.err.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 | 0 | 0 | 07:38:54.8750942 |
| `xchk_t4.m` | 790 | `838F833A853E28C6E6AB3D290EFBCBF30AFF7E7258B1602AFEFF82EDEFAFEB7D` | 18 | 0 | 0 | 07:34:25.4395617 |
| `xchk_t4.out.bin` | 162 | `920C7A87E66DCE867D85780987093286CE87C6B1199CCDB4086B6C9CB93C0646` | 5 | 5 | 0 | 07:36:11.0496691 |
| `xchk_t4.err.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 | 0 | 0 | 07:35:59.2557466 |
| `xchk_run.ps1`（驱动，ASCII-only，`$PSScriptRoot` 取目录） | 2098 | `E32D3F29E7A21A43007E19FFC3D820F08CB3E28BAF9EA73A17087981E200C590` | 54 | 0 | 0 | 07:37:33.2990903 |
| `xchk_meta.ps1`（七元台账，只读） | 752 | `C88380AB4F8A7C0254F0A8BE5F2A215047C90AE8C0B468AC4B3ED5213115A759` | 16 | 0 | 0 | 07:39:36.9945166 |
| `xchk_show.ps1`（调试件，dump 失败版 stderr 字节） | 508 | `F25074FED6AE63B45BF78939A4E6EE983F9D03BFF099A7D0A07E28660C57A7B2` | 12 | 0 | 0 | 07:36:24.7088814 |

全部 `BARE_LF = LF − CR`（`CR ≤ LF`，各件 CR 与 LF 相等 ⇒ 全 CRLF，与 MATLAB 在 Windows 的 stdout 一致）；BOM 全 0。

---

## 2 证据（逐行原文）

### X1 `x = []; x.a = 1;` — EXIT=0，`xchk_t1.out.bin` 230 B / `3D5CF43E…B63C1`

```
ASSERT|X1|class=struct|EXPECT=double
ASSERT|X1|size=[1 1]|EXPECT=[1 1]
ASSERT|X1|numel=1|EXPECT=1
ASSERT|X1|ndims=2|EXPECT=2
ASSERT|X1|isfield_a=1|EXPECT=1
ASSERT|X1|value_a=1|EXPECT=1
ASSERT_COUNT|X1|EXPECT_N=6|ACTUAL_N=6
```

第 1 行是**我预判错误的公开登记**：我写脚本时按「空 double 赋字段后仍是 double 的 1×1」预写 `EXPECT=double`，实测 `struct`。保留原样不改（R8：不改口径让预测成立），它同时证明这些 `EXPECT=` 是先验预写而非事后照抄 runtime。

### X2 `x = zeros(0,3); x.a = 1;` — EXIT=0，`xchk_t2.out.bin` 272 B / `AE79A4F8…B2A744`

```
ASSERT|X2|size_before=[0 3]|EXPECT=[0 3]
ASSERT|X2|class=struct|EXPECT=double
ASSERT|X2|size=[1 1]|EXPECT=[1 1]
ASSERT|X2|numel=1|EXPECT=1
ASSERT|X2|ndims=2|EXPECT=2
ASSERT|X2|isfield_a=1|EXPECT=1
ASSERT|X2|value_a=1|EXPECT=1
ASSERT_COUNT|X2|EXPECT_N=7|ACTUAL_N=7
```

**关键判据已取到**：`size` = **`[1 1]`**，不是 `[0 3]`。即 0×3 的双精度空矩阵在字段赋值时**尺寸被替换为 1×1**，原尺寸不留。`size_before=[0 3]` 是同一脚本内赋值前的自证（排除脚本写错对象）。class 也是我预判错（预写 double，实为 struct），同样保留原样。

### X3 `y = 5; y.a = 1;`（try/catch）— EXIT=0，`xchk_t3.out.bin` 465 B / `53ABEC83…AD3C55`

```
ASSERT|X3|errored=1|EXPECT=1
ASSERT|X3|err_id=[MATLAB:structAssToNonStruct]
ASSERT|X3|msg_bytes_utf8=86
ASSERT|X3|msg_chars=34
ASSERT|X3|msg_sha256=819a547dd73a1c44d29737c35d41f28b9f8024815d94246ca079c3eb99de4b01|src=dotnet
ASSERT|X3|msg_utf8_hex=e697a0e6b395e689a7e8a18ce8b58be580bcefbc8ce59ba0e4b8bae7b1bbe59e8b...
ASSERT_COUNT|X3|EXPECT_N=6|ACTUAL_N=6
```

- identifier：**`MATLAB:structAssToNonStruct`**（不是空 identifier）。
- message 的 **UTF-8 字节数 = 86**、**字符数 = 34**、**UTF-8 字节 sha256 = `819a547dd73a1c44d29737c35d41f28b9f8024815d94246ca079c3eb99de4b01`**（`src=dotnet`，`System.Security.Cryptography.SHA256.Create()` 成功，未走 java 回退）。
- hex 全文（86 字节 ⇒ **172 个 hex 字符**，即 message 的 UTF-8 字节）解码 = 「无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。」
- 该消息是**中文**：本机 R2026a 为中文 locale。**跨 locale 比对必须注意**（见 §5 风险 R1）。

**locale 溯源（Leader 硬要求：message 的字节数/sha 必须同时给 locale 取法与采于时刻）**

同一观测点的两次重复采集（同机、同 MATLAB、同 locale、同脚本逻辑），**同一 sha**：

| 采集点 | 采于时刻 | locale 取法（原文） | message 指纹 |
|---|---|---|---|
| X3（`xchk_t3.out.bin` 465 B / `53ABEC83…AD3C55`） | 07:39:05.6762303（文件 mtime） | 该次运行**未**同时记 locale | 86 B / 34 字符 / `819a547d…de4b01` |
| X3B（`xchk_t3b.out.bin` 628 B / `C1C754F39493F01AF7A44A5E6ACE4C752F07A0C795B1186A96334DC9A678335F`） | 07:53:24.2497716（文件 mtime）；脚本内 `sampled_at=2026-12-11T07:53:22` | **同一进程内**打印：`feature('locale').messages=zh_CN.UTF-8`、`CultureInfo.CurrentCulture.Name=zh-CN`、`feature('DefaultCharacterSet')=UTF-8` | 86 B / 34 字符 / `819a547d…de4b01` |

- X3B 是为补上面那个弱点特意新写的（`xchk_t3b.m` 1,796 B / `0F49D93E32B1F0C25FE5327FF221AC9F6E5C98DA1380E1546F8AD4B1EE2BD5D0`，`ASSERT_COUNT|X3B|EXPECT_N=10|ACTUAL_N=10`），目的是让 **locale 与 message 指纹出自同一次运行**，而不是事后补猜。同机同 locale 的两次重复采集得到同 sha ⇒ **只证明可重复，不构成两个独立观测点**（观测点仍 n=1）。独立性要求**条件不同**（不同 locale / 不同 MATLAB 版本 / 不同机器 / 不同实现）且能解释差异来源；能当第二观测点的是 platform 交叉抽 1 格（不同人、不同脚本、不同时刻）。
- 另一次采集（另一支脚本，同机同 locale，同样只算同一观测点的重采，**不构成独立观测点**） `xchk_locale.m` 1,554 B / `164EB8FDECA66BBEF5ACD0537740594D18F7C04124AD849683BB206BE44AA8FF`，输出 `xchk_locale.out.txt` 800 B / `ED6A462362ED9399B71CC2D28874501A76CB9DC2C6969B61498F266222FCB6E0` / 07:51:31.3080237，`sampled_at=2026-12-11T07:51:19`）：`LANG=C.GBK`、`LC_ALL=`（空）、`DefaultCharacterSet=UTF-8`、`culture_name=zh-CN`、`feature_locale.messages=zh_CN.UTF-8`、`fl_numeric=en_US_POSIX.UTF-8`、`matlab_version=26.1.0.3203278 (R2026a)`。
- **决定 message 语言的是 `feature('locale').messages`（= `zh_CN.UTF-8`），不是 `LANG`**：本次 `LANG=C.GBK` 而消息仍是中文，说明这条链由 MATLAB 自己的 locale 管理器决定 —— 拿 `LANG` 去判 message 语言会判错。
- **identifier 不受 locale 影响**（`MATLAB:structAssToNonStruct` 为 ASCII 常量），单独声明：比 identifier 可跨 locale 直接比；比 message 必须先对齐 `messages` locale。

### X4（仅 X1 变体）`x = []; x.a = 1; x.b = 2;` — EXIT=0，`xchk_t4.out.bin` 162 B / `920C7A87…93C0646`

```
ASSERT|X4|appended=1|EXPECT=1
ASSERT|X4|nfields=2|EXPECT=2
ASSERT|X4|order=a,b|EXPECT=a,b
ASSERT|X4|value_b=2|EXPECT=2
ASSERT_COUNT|X4|EXPECT_N=4|ACTUAL_N=4
```

结论：`b` 是**追加**、不报错；`fieldnames` 顺序 = 插入序 `a,b`。

---

## 3 三步追溯（含一次失败，如实登记）

1. 第 1 次 `xchk_t3`：EXIT=**1**、`xchk_t3.out.bin` **0 B**、err **151 B**。原因是我写了 MATLAB 不支持的 .NET 静态调用语法 `System.Security.Cryptography.SHA256::Create()`（`::` 是 MATLAB 自己的包内静态方法语法）。err 原文（UTF-8 解码）：`{文件: …\xchk_t3.m 行: 25 列: 45` / `运算符的使用无效。` / `}`。
2. 第 2 次：改用 `.Create()`，跑通，但我在输出里 `fprintf` 了 message 原文 ⇒ `xchk_t3.out.bin` 377 B / `A6F804A127076F28B8333A40AE678D7269B371DB6F45297CAEEFD380E9F88D52`，中文以 GBK 落盘，**编码不可信**（正是您提醒的那点）。
3. 第 3 次（定版）：把原文行换成 **UTF-8 hex 行**，输出变纯 ASCII ⇒ 465 B / `53ABEC83…AD3C55`。第 2 版被同名覆盖、不保留，其 sha 记在此供追溯。

---

## 4 与 runtime 输出的对照（**我的全部输出落盘之后**才读）

时序自证：我的脚本 mtime 07:34:08–07:34:25（早于首次运行 07:35:17）；我的 4 个输出 mtime 07:35:27–07:39:05；runtime 的 `fb2_ml.out.bin` mtime 07:27:45、`fb3_ml.out.bin` 07:29:05（早于我，但我读取时刻 ≥07:40）。**先自己的、后他的**，符合您的防自洽要求。

| 判据 | 我的值（独立） | runtime 的值（只读，未覆盖） | 是否一致 |
|---|---|---|---|
| X1 `x=[];x.a=1` 后的 class | `struct` | `G1 after class=struct numel=1 fields=a a=1`（fb3）/ `FA6 OK class=struct`（fb2） | **一致** |
| X2 `zeros(0,3)` 后 size | **`[1 1]`**（赋值前 `[0 3]`） | fb3 未单列 after-size，仅 `after class=struct` | 我的补充（他未取）|
| X3 identifier | `MATLAB:structAssToNonStruct` | `G4 id=[MATLAB:structAssToNonStruct]` | **一致** |
| X3 message | 86 B / 34 字符 / sha `819a547d…de4b01` | 文本「无法执行赋值，因为类型为 double 的变量不支持使用点进行索引。」 | **一致**（我用 hex+sha 固定，他用文本；二者同源）|
| X4 `x.b=2` | 追加成功，`fields=a,b` | `FA9 OK fields=a,b` | **一致** |

**`fb3` 的 `G3` 行（由 Leader 07:48 明示，不是我的推断）**：`G3` = `w = []; w(2) = 3` → `double` 1×2 `[0 3]`，是**索引赋值的对照格**，用来说明「空值加字段变 struct」这条规则**不扩散到索引赋值**。我此前把它挂起（不解释他人输出）的做法是对的；这条含义由 Leader 给出，我只记录、不据此改判。

**我没有覆盖 runtime 的任何文件**：`fb2_ml.out.bin` 193 B / `51C8F2EF…044C75`、`fb3_ml.out.bin` 419 B / `F2E66506…CC6492`，mtime 仍为 07:27:45 / 07:29:05，均早于我 07:34 起的运行。另：目录里 07:39 出现了 runtime 新件的 `sh1_ml.out.bin`（571 B / `4CF6E033…856A2A`），与我的运行并发，互不覆盖。

---

## 5 风险与阻塞

- **R1（已按 Leader 要求收紧，落地见 §2 X3 的 locale 段）**：X3 的 message 是**中文**；`feature('locale').messages` 一变，同一条错误的 UTF-8 字节数与 sha256 就会变；**identifier 不受 locale 影响**，可跨 locale 直接比。故本报告凡出现 message 指纹，一律附「locale 取法 + 采于时刻」，且只在 `messages=zh_CN.UTF-8` 之间可比。07:39:05 与 07:53:22 是**同一观测点的重复采集**（同机、同 MATLAB、同 locale），只证可重复，观测点数仍为 1；把 n 提上去必须靠**条件不同**的第二点（platform 交叉抽 1 格：不同人、不同脚本、不同时刻），再加上 runtime 那一点才算独立确认。
- **R2（我不解释他人输出）**：fb3 行 `G3 class=double size=[1 2] val=[0 3]` 我看不出 `size=[1 2]` 与 `val=[0 3]` 的对应关系（像是把他的 size 拼在了 1×2 数组里），按「不推测他人产物」原则**不解释、不判**，交您或 runtime 澄清。
- **R3（断言数的口径）**：您写「EXPECT_N=3 / ACTUAL_N=3」，我按各格实际断言条数落地（X1=6、X2=7、X3=6、X4=4），每格 `MATCH`。若您要的是「每格固定 3 条」，请明示，我重打一版；当前版本每条断言都带 `|EXPECT=` 或明确无语义的锚值，逐条可判。
- 无阻塞：三格 + 额外格**全部取到**，无「取不到」项。

---

## 6 结论

**GO（这三条真值在我这一侧独立成立）**

- X1：`x=[];x.a=1` ⇒ `class=struct`、`size=[1 1]`、`numel=1`、`ndims=2`、`isfield=1`、`x.a=1`。
- X2：`x=zeros(0,3);x.a=1` ⇒ **`size=[1 1]`**（原 `[0 3]` 被替换）、`class=struct`、`numel=1`。**关键判据已取到，不是「取不到」。**
- X3：抛错，`identifier=MATLAB:structAssToNonStruct`，message 86 UTF-8 字节 / 34 字符 / sha `819a547d…de4b01`（中文 locale）。
- 额外：`x.b=2` 追加成功，`fieldnames` 顺序 `a,b`。

**覆盖了什么**：四格的 class / size / numel / ndims / isfield / 值 / identifier / message 字节级指纹；「赋值前尺寸」对照；`fieldnames` 顺序与追加行为；runtime 三格（fb2/fb3）在我落盘之后的只读交叉核对。

**没覆盖什么**：其他容器类型（cell / string / table / 类对象）赋字段自动创建；嵌套字段链（`x.a.b=1`）；`struct` 数组元素字段自动创建；跨 locale 的 message 字节等价；runtime 其余未在 fb2/fb3 出现的格；fb3 `G3` 行的含义（已由 Leader 07:48 明示，见 §4，此处不再是缺口）。
