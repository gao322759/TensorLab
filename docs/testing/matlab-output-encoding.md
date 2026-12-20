# MATLAB 输出采集编码规范

> **状态**：2026-12-07 定稿（`TL-ML-OUTPUT-UTF8` **r7**）。本文所有结论都有本轮实测的 hex / 字节数 / 命令原文支撑；
> 凡是推断均单独标注「推断」。本文件是团队内 MATLAB 输出编码问题的唯一权威规范。
>
> **四层结论（一句话版）**：
> ① MATLAB R2026a `-batch` 写 stdout/stderr 的**就是 UTF-8 字节**（不是写入侧损坏）；
> ② 「GBK 解 UTF-8」只是现象概括，正确路径（`spawnSync`+Buffer+UTF-8）拿到完全正常；
> ③ **`-batch` 输出重定向到文件，落盘即合法 UTF-8** —— 重定向不是敌人，风险在读侧与后处理；
> ④ **mojibake 可逆 ≠ 无损**：936 解码会把不可映射字节换成墓碑，多字节字符的**尾字节永久丢失**。
>
> **判据（分两档，别混成一条）**：
> - **一般文件：两合一** —— 往返 `Buffer.compare(Buffer.from(text,'utf8'), raw) === 0` **且** `U+FFFD` 计数 = 0；
> - **已知原文不含 `?` 的 MATLAB 错误流：三合一** —— 再加 `?` 计数 = 0（本轮 74 条实测 `?`=0，场景成立）。
> - `U+FFFD > 0` ⇒ **一票否决**；`? > 0` ⇒ 判「**非无损、只能当可读参考**」，但**不判「数据不可用」**（合法原文可能自带问号，需人工确认）。
>   这两件事不要写成一条。
>
> **`?` 不是普通字符，是丢字节的墓碑。** 不得因为「读得通」就判无损（§5）。
>
> **本仓库现状一句话**：真实断点已定位到 `tests/toolbox_compare.mjs:496` 传的 **`"gbk"`**（见 §10）。
>
> **本文档自身含少量 `U+FFFD`**（引用的乱码原文与墓碑形态，出现在 §4.1、§8 等处）：都是**故意引用**，
> 不是本文档被损坏——用 §8 的自查命令扫到本文件时请跳过或按上下文确认。

---

## 1. 首要硬规矩：任何解码都必须 **fatal**，禁止静默替换

| 语言 | 正确写法 | 反例（禁止） |
|---|---|---|
| Node | `new TextDecoder('utf-8', { fatal: true })` | `new TextDecoder('utf-8')`（默认非 fatal） |
| C# / PowerShell | `new UTF8Encoding(false, true)`（第二参 `true` = 抛异常）；或 `[Text.Encoding]::GetEncoding(936, [Text.EncoderFallback]::ExceptionFallback, [Text.DecoderFallback]::ExceptionFallback)` | `[Text.Encoding]::UTF8.GetString($bytes)`（非 fatal） |
| Python | `bytes.decode('utf-8')`（**errors 默认就是 `strict`**） | `errors='replace'` |
| Rust | `std::str::from_utf8(&bytes)?` | `String::from_utf8_lossy` |

**解码失败就抛，不得 catch 后继续。**

**理由**：non-fatal 解码会把**本来可以精确定位的字节损坏**，固化成「文件里一处不明字符」——
损坏点从「一个可复现的字节错误」降级成「一份看起来只是有点怪的数据」。

**本轮反例就是 `ml_errs_fixed.txt` 的 109 处 `EF BF BD`**：它是用非 fatal 路径一路解下来的，
109 个丢字节点全部变成 U+FFFD 混在正文里，再也分不清「哪一处是原始数据、哪一处是解码造成的」。
**若当时就 fatal，脚本会在第一处 `E3 80 3F`（句号尾字节已被换成 `?`）当场报错**，
我们当场就能定位到「哪一步、哪个字节」，而不是事后靠数字墓碑去猜。

> 推论：**采集/搬运路径上一律 fatal**；确实需要在展示层容错时，单独做一次「宽容解码」，
> 并且必须把宽容解码的结果标记为**非证据**。不允许在采集链上静默替换。

---

## 2. 正确写法（命令级）

### 2.1 Node（首选；本仓库与 app-ide 已验证的形态）

```js
import { spawnSync } from 'node:child_process';
const res = spawnSync(MATLAB, ['-batch', scriptName], {
  cwd: workdir,
  encoding: null,              // ← 关键：**显式**要 Buffer。不写 = 默认 utf8 解 = 静默替换
  maxBuffer: 256 * 1024 * 1024,
  windowsHide: true,
});
const raw  = res.stdout;                                          // Buffer（不是 string）
const text = new TextDecoder('utf-8', { fatal: true }).decode(raw); // 坏字节直接抛
// 三合一自检：
// ① Buffer.compare(Buffer.from(text,'utf8'), raw) === 0
// ② (text.match(/\uFFFD/g) || []).length === 0
// ③ (text.match(/\?/g)     || []).length === 0
```

`encoding: 'buffer'` 与 `encoding: null` 等价，都拿 Buffer；**必须显式写出来**，因为「不写」等于默认 utf8。

### 2.2 Python

```python
import subprocess
p = subprocess.run([MATLAB, '-batch', script], capture_output=True)   # 不要 text=True
text = p.stdout.decode('utf-8')        # errors 默认 strict，失败即抛
```

### 2.3 写盘路径的正确认知（层 3）

**`-batch` 把输出重定向到文件，落盘就是合法 UTF-8 —— 不需要找任何编码开关。**

| 方式 | 实测 | 判定 |
|---|---|---|
| `Start-Process -RedirectStandardOutput`（**无编码参数**） | toolbox-lead 的 `target/tmp-classify/w31/ml_fm.log`（4 934 B）UTF-8 解出 `"d2c" 命令的 "matched" 方法不能用于具有奇数重数负实零点的模型。`；GBK 解找不到 `命令的`；无 GBK 引导字节 `A1B8`/`A3A8` | ✅ 字节透传 |
| `cmd /c "... > out.txt 2>&1"` | 本轮实测 161 B，hex 前缀 `… 20 E4 B8 AD E6 96 87 …`（`E4 B8 AD`=`中`），UTF-8 解出完整正确中文 | ✅ 字节透传 |
| `spawnSync(..., stdio:['ignore', fd, fd])` | runner `:357-361` 就是这么做的 | ✅ 字节透传 |

**⇒ 风险不在写盘，在读侧与后处理**：用错编码解析、`toString()` 默认编码、二次写盘转码。
**不要把这条记成「禁止重定向」**（旧版规范写错过，已由层 3 实测纠正）。

读回时按字节：

```powershell
$bytes = [System.IO.File]::ReadAllBytes($path)
[Text.Encoding]::GetEncoding(936, [Text.EncoderFallback]::ExceptionFallback, [Text.DecoderFallback]::ExceptionFallback)  # 仅在确实要 GBK 时
$utf8  = New-Object System.Text.UTF8Encoding($false, $true)
```

### 2.4 四个已踩过的坑（app-ide-lead 04:0x 实测，脚本 `target/tmp-evidence-19/evidence.mjs`）

| # | 坑 | 做法 |
|---|---|---|
| 1 | **不传 `encoding` ⇒ 默认 utf8 静默替换** | 显式 `encoding: null`；解码 `TextDecoder('utf-8',{fatal:true})`。**与 numeric 那 109 处墓碑是同一个错，只是发生在 Node 侧** |
| 2 | 用 `bin\matlab.exe` 起不来 | 用 `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`；`bin\matlab.exe` 是启动器，非管理员上下文 `spawnSync` 会 `EACCES`（「请求的操作需要提升」） |
| 3 | 用 shell 落文件 | **三分**：① PowerShell **管道 `\|`** 必转码（§4.1，禁止）；② PowerShell **`>` / `*>`** 本机实测 **0 B**（§4.2，不可用）；③ **`cmd >` 与 `Start-Process -RedirectStandardOutput` 可用**（字节透传），但**读回必须按字节**。最省事还是 `fs.writeFileSync(f, out)` 直写 Buffer |
| 4 | TL 侧长用例被 124 掐断 | `spawnSync` 的 `env` 里设 `TENSORLAB_RUN_TIMEOUT_MS=600000`，否则 CLI 默认 30 s |

可直接复核的现成数据：`target\tmp-evidence-19\runs.json` 每条都有 `outB64`（原始 stdout 的 base64），
解出来即当年的原始 bytes，**不必重跑 MATLAB**。

---

## 3. hex 判别：三字节 UTF-8 vs 双字节 GBK

**判据只有字节，不看控制台观感。**

| 字符 | UTF-8（3 字节） | GBK（2 字节） |
|---|---|---|
| `未` | `E6 9C AA` | `CE B4` |
| `中` | `E4 B8 AD` | `D6 D0` |
| `错` | `E9 94 99` | `B4 ED` |
| `。` | `E3 80 82` | `A1 A3` |

- UTF-8 汉字/全角标点：**3 字节**，首字节 `E4`–`E9`（标点 `E3`/`EF`）；
  （**完整口径**：UTF-8 是 **1–4 字节**的自定界编码——ASCII 1 字节、欧洲字母 2 字节、CJK/全角标点 3 字节、
  BMP 外字符 4 字节（如 emoji）。本仓库需要判断的场景只涉及 3 字节 CJK，但**不要**把「UTF-8 就是 1–3 字节」写进任何文档。）
- GBK 汉字：**2 字节**，首字节 `81`–`FE`；
- 判「是不是 UTF-8」：看是否出现三字节模式；**最稳的是 `UTF8Encoding(false, true)` / `TextDecoder('utf-8',{fatal:true})` 严格解一遍，能过就是 UTF-8**。

### 3.1 事实基线（层 1 / 层 2 的实证）

环境：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`，`feature('DefaultCharacterSet')` = `UTF-8`。

探针 `wrongpath/probe_zh.m`：

```matlab
fprintf('TLMSG-STDOUT 中文错误消息：参数 A 必须为正整数。\n');
error('TL:Probe:Chinese', '中文错误消息：参数 A 必须为正整数。');
```

| 通道 | 字节数 | 首 32 字节 hex | 说明 |
|---|---|---|---|
| stdout | 66 | `54 4C 4D 53 47 2D 53 54 44 4F 55 54 20 E4 B8 AD E6 96 87 E9 94 99 E8 AF AF E6 B6 88 E6 81 AF EF` | `E4 B8 AD` = `中`（3 字节） |
| stderr | 95 | `7B 08 E9 94 99 E8 AF AF E4 BD BF E7 94 A8 20 70 72 6F 62 65 5F 7A 68 20 28 E7 AC AC 20 33 20 E8` | `E9 94 99 E8 AF AF` = `错误`；`E7 AC AC` = `第` |

**stderr 也是 UTF-8**（常被忽略：`错误使用 probe_zh (第 3 行)` 整段都是三字节序列）。

另一组（app-ide 第 1 段，零外部进程，只读 `runs.json` 的 base64）：`ml_plain` 分支 3 152 B 首部
`43 41 53 45 20 6D 69 6E 72 65 61 6C …`（`CASE minreal…`）；`TextDecoder('utf-8',{fatal:true})` 整段通过、
往返 `Buffer.compare === 0`、**U+FFFD = 0**；同批 bytes 用 GBK 解得 `閺堫亜鐣炬稊…`。

---

## 4. 反面例子（全部本轮实测，含复现命令）

### 4.1 PowerShell 管道：把 native 输出当文本收 → 按 936 解码 → 写盘即乱码

```powershell
& $ML -batch probe_zh 2>&1 | Out-File -FilePath C3_ps_pipe.txt -Encoding utf8
```

实测 `C3_ps_pipe.txt` = **582 B，带 BOM**（`EF BB BF`），用 UTF-8 读出的原文：

```text
?TLMSG-STDOUT 涓?鏂囬敊璇?娑堟伅锛氬弬鏁?A 蹇呴』涓烘?ｆ暣鏁般??
MATLAB.exe : {閿欒??浣跨敤 probe_zh (绗?3 琛?
...
涓?鏂囬敊璇?娑堟伅锛氬弬鏁?A 蹇呴』涓烘?ｆ暣鏁般??
```

hex（BOM 之后）：`54 4C 4D 53 47 2D 53 54 44 4F 55 54 20 E6 B6 93 EE 85 9F E6 9E 83 E9 96 BF E6 AC 92 EE 87 A4 …`

- `E6 B6 93` 等是**UTF-8 编码的乱码字符**（不是原始中文）；
- `EE 85 9F`、`EE 87 A4` 是 **CP936 私有区码位（U+E15F / U+E1E4）** —— 已不可逆；
- `鏁般??` 里的墓碑是**解不出的字节被替换**，同样不可逆。

**机理**：PowerShell 用 `[Console]::OutputEncoding`（本机 `gb2312` / 936）把 native 的 UTF-8 字节**解码成字符串**，
再按 `-Encoding utf8` 写盘 ⇒ 一步 936 解码把 UTF-8 烫成乱码，写盘时已是乱码字符串。

### 4.2 PowerShell `>` / `*>` 本机实测未写入（记录事实，不作推荐）

```powershell
& $ML -batch probe_zh 2>&1 > C1_ps_redirect.txt      # 0 B
& $ML -batch probe_zh *> C2_ps_star.txt               # 0 B
```

两文件均为 **0 字节**。原因未定（推断与 native 命令非零退出时 PS 的错误记录包装有关，**未验证**）。
结论：**不要把 PowerShell 的 `>`/`*>` 当采集手段**；要落盘就用 `Start-Process -RedirectStandardOutput`（§2.3）。

### 4.3 读取侧：`Get-Content` 默认按 ANSI/936 解 UTF-8 文件

同一条正确 UTF-8（`D_utf8.txt`，66 B）：

```text
Get-Content D_utf8.txt                  → TLMSG-STDOUT 涓?鏂囬敊璇?娑堟伅锛氬弬鏁?A 蹇呴』涓烘?ｆ暣鏁般??   ← 乱码
Get-Content D_utf8.txt -Encoding UTF8   → TLMSG-STDOUT 中文错误消息：参数 A 必须为正整数。          ← 正确
```

字节从未动过（仍是 `E4 B8 AD` = `中`）——**坏在读取方**。

### 4.4 已被实测推翻的旧说法（保留以免复活）

| 旧说法 | 实测结论 |
|---|---|
| 「`>` 重定向会按代码页 936 转码，所以禁止重定向」 | **不成立**（§2.3 三条实测：cmd `>`、`Start-Process -RedirectStandardOutput`、`stdio:[fd,fd]` 全是字节透传） |
| 「MATLAB 写入时即损坏」 | **不成立**（§3.1 hex） |
| 「mojibake 可逆 ⇒ 可无损还原」 | **不成立**（§5：每条都丢尾字节） |

### 4.5 读取侧的第二副面孔：`Get-Content` 按 936 读 UTF-8 会**吞掉换行**、行号整体错位

> **一句话结论（先看这句，再看机理）**
> **正确顺序 = 按字节还原（fatal）→ 剥 BOM（`EF BB BF`）→ 按行切分 → 首行锚定。**
>
> 顺序反了各自会怎样：
> - **先解码再剥 BOM**：BOM 变成 `\uFEFF` 污染首字符，`startsWith('CASE ')` / `JSON.parse` 直接失败；
> - **不剥 BOM 就按行切/锚定**：首条记录被静默少算（本节 `allmargin` 被数成 6 条的实例）；
> - **不显式指定编码就读**（PS 5.1 `Get-Content` 默认 ANSI/936）：行号整体错位（111 被报成 88）。
>
> 下面的实测与机理是"为什么这句话成立"的证据，**不是**必须先读的前置。

这是同一个坑（936 读 UTF-8）的**另一种表现**，比乱码更危险——**不乱码的地方你一眼看不出来，但行号已经全错**。

**2026-12-07 11:0x 实测**（门禁脚本 `tools/gates.ps1` 的 `asserts` stage 踩到）：

```powershell
# 错误写法（PS 5.1 Get-Content 默认按 ANSI/936）
$ln=0; foreach($line in (Get-Content 'crates/tl-kernel/tests/k2_scalar_colon.rs')){ $ln++; if($line -match 'real\(v\)'){ "$ln : ..." } }
→ 88 :  （内容其实是注释 + 111 行的代码**粘在一起**）
→ 152: ...

# 正确写法
$ln=0; foreach($line in (Get-Content 'crates/tl-kernel/tests/k2_scalar_colon.rs' -Encoding UTF8)){ ... }
→ 111 : ...
→ 191 : ...
```

**机理**：936 是双字节编码，**前导字节（`81`–`FE`）无条件吞掉紧随其后的一个字节**。UTF-8 中文序列里有大量落在 936 前导区间的字节，
一旦某个续字节被当成了前导、而它的"下一个字节"恰好是 `0x0A`（换行），**这个换行就被吃掉**：

- 行数变少、相邻行**粘连**；
- 任何按行号的定位（报错行号、审查指认、`Select-String` 行号）**整体错位**；
- 而且**不报错、不乱码到一眼可辨**——本次正是把 **111 行报成 88 行**。

**规矩**：

> **任何按行读取代码/日志的 PowerShell 脚本，必须显式 `-Encoding UTF8`。**
> 未显式编码的 `Get-Content` / `Select-String` / `Import-Csv` 在本仓库一律视为**错误采集**。
> 与之等价的 Node 侧硬规矩是 `TextDecoder(..., {fatal:true})`（§1）——两边都是"不许猜码页"。

**反向提醒（写的那一侧）**：PS 5.1 的 `Set-Content` / `Out-File` 指定 `-Encoding UTF8` 时**默认写 BOM（`EF BB BF`）**。
⇒ **读回时必须能容忍并剥掉 BOM**，否则：
- 首行首字段被 BOM 污染（`\uFEFF{"a":1}`、`\uFEFFCASE xxx`），`JSON.parse` / 首行锚定直接失败；
- 按行切分后"第一行"其实带着不可见字符，肉眼与 hex 不一致。

> **两类文件要分开对待，别把这条规矩套反了（2026-12-07 12:2x 实测补充）**：
> - **数据 / 报告 / 日志文件 → 去 BOM**（否则首行锚定失效）；
> - **`PowerShell 5.1` 要执行的 `.ps1` 脚本本身 → 必须留 BOM**。5.1 读无 BOM 的 UTF-8 脚本会按 ANSI/936 解析，
>   脚本里的中文注释与字符串直接乱码（甚至引号被判错）。本仓库 `tools/gates.ps1` **带 BOM 且必须继续带**。
>   即：**BOM 的去留取决于"谁读它"——不是一条全局规则。**

本仓库已踩过的实例：`C:\Users\Public\k2ml\ml_out.log` **带 BOM**（首 6 字节 `EF BB BF 43 41 53`），
导致按 `^CASE ` 做首行锚定的人少算一条 CASE（numeric 把 `allmargin` 数成 6 条而不是 7 条）。
**顺序**：见本节开头的「一句话结论」（还原 → 剥 BOM → 按行切 → 锚定）；
免 BOM 写法：`[IO.File]::WriteAllText($p, $s, (New-Object System.Text.UTF8Encoding($false)))`
或 Node 的 `fs.writeFileSync(p, s, 'utf8')`（Node 不写 BOM）。

---

## 5. 可逆的边界：mojibake 可逆，但丢尾字节（层 4）

### 5.1 可逆的那一部分：原理

当损坏是**唯一一步**「UTF-8 字节 `B` 被按 GBK 解码成字符串 `S`，`S` 再按 UTF-8 写盘」时，可逆：

```powershell
# 两个方向都必须 fatal（§1）
$utf8Fatal = New-Object System.Text.UTF8Encoding($false, $true)
$gbkFatal  = [Text.Encoding]::GetEncoding(936, [Text.EncoderFallback]::ExceptionFallback, [Text.DecoderFallback]::ExceptionFallback)
$utf8Fatal.GetString( $gbkFatal.GetBytes($mojibake) )
```

> 用非 fatal 版本也能「还原」，但那正是 `ml_errs_fixed.txt` 里 109 处 `EF BF BD` 的来源：
> 丢字节被静默吞掉、事后无从定位。规范一律用上面的 fatal 版。

Node 侧没有内置 gbk 编解码（需 `iconv-lite`，且默认不抛错），因此**本仓库立场：能重取就重取，不依赖还原**。

### 5.2 不可逆的那一部分：936 把尾字节换成墓碑，永久丢失

UTF-8 的一个汉字/全角标点是 3 字节，如句号 `。` = **`E3 80 82`**。
按 GBK（双字节）解时，`E3 80` 可能刚好凑成一个合法 GBK 字符，**剩下的 `0x82` 单字节无法映射**
→ 解码器把它替换成墓碑 → **原始 `0x82` 永久消失**，逆运算也还原不回来。

实测尾码点：

```text
「输出参数太多」 + U+FFFD + U+003F      ← 句号 E3 80 82 的第三字节 0x82 已被换成墓碑
```

### 5.3 实测数据（三组独立测量，互相印证）

| 样本 | `U+FFFD` | `?`（U+003F） | 说明 |
|---|---:|---:|---|
| `C:\Users\Public\k2ml\ml_out.log`（mojibake 原样，.NET/936 解码产物） | 0 | **261**（170 / 5638 行） | numeric 实测 |
| `.tmp\k2probe\ml_errs_fixed.txt`（还原后 74 条） | **109** | **109** | numeric 实测；`EF BF BD` 也出现 **109** 次，三数相等自洽 |
| `target/toolbox-tests/last-run-20261207-051034.log`（runner 归档，Node `TextDecoder('gbk')` 产物） | **24** | 0 | 本轮实测 |
| `target/toolbox-tests/last-run.log`（同轮原始字节，**未过解码**） | **0** | **0** | 本轮实测 |

**墓碑数量 = 被永久丢弃的字节数。** 注意墓碑形态随解码器而变：

| 解码实现 | 不可映射字节变成 |
|---|---|
| .NET / PowerShell `GetEncoding(936)` | `?`（`0x3F`） |
| Node `new TextDecoder('gbk')` | `U+FFFD`（`EF BF BD`） |
| 936 控制台显示 | 会把 `U+FFFD` **显示成 `?`** |

⇒ **肉眼看到的 `?` 不能区分两者，必须按码点计数。**

### 5.4 判据：两合一 / 三合一（缺一不算「无损」）

```js
const raw  = readFileSync(p);                                      // Buffer
const text = new TextDecoder('utf-8', { fatal: true }).decode(raw);  // 失败即抛
const ok1  = Buffer.compare(Buffer.from(text, 'utf8'), raw) === 0;   // ① 往返逐字节相同
const ok2  = (text.match(/\uFFFD/g) || []).length === 0;             // ② U+FFFD = 0
const ok3  = (text.match(/\?/g)     || []).length === 0;             // ③ ? = 0（仅当已知原文不含 ?）
const losslessGeneral = ok1 && ok2;              // 一般文件：两合一
const losslessStrict  = ok1 && ok2 && ok3;       // MATLAB 错误流：三合一
```

- ① 只证明「文件是合法 UTF-8」，**证明不了内容没被烫过**（§10.1 的归档日志 ① 成立、却已有 24 个墓碑）；
- ② `U+FFFD > 0` ⇒ **一票否决**：必然丢过字节；
- ③ `? > 0` ⇒ 判「**非无损、只能当可读参考**」，**但不判「数据不可用」** —— 合法原文本身可能含问号，
  此时按上下文人工确认（例：MATLAB 错误流里本轮 `?`=0，故 `?` 出现即异常；一般日志里 `?` 可能合法）。

> **`?` 不是普通字符，是丢字节的墓碑。** 不得因为「读得通」「大意对」「能分出 6a/6b」就判无损；
> 但也不得把它当「数据不可用」的判决——两件事分开写、分开判。

### 5.5 由此产生的降级（本仓库当前口径）

- `.tmp\k2probe\ml_errs_fixed.txt` **降级为「可读参考」**（且须标注 **非无损**），
  **不得作 `Buffer.compare` 基准** —— 它自带 109 个墓碑，比了天然不等，失败也不证明任何事；
- 字节级验证只能做在**新采数据内部**：raw → fatal 解码 → 往返一致（§6）。

### 5.6 BOM：三层，不要写成一层

**① BOM 本身可还原**：`EF BB BF` 若被 936 解过会变成 `锘`（再按 UTF-8 存盘就是 `E9 94 98`），属**可逆**损坏，与 §5.1 的还原同一路径处理。

**② 剥 BOM 的时点：还原之后、按行切之前**：正确顺序是 **先按字节做还原（fatal）→ 剥 BOM（`EF BB BF`）→ 再按行切分**。先解码会把 BOM 变成 `\uFEFF` 污染首字符，导致 `startsWith('CASE ')` 之类判定失效。
（若文件**从未**被 936 解过，则「先剥 BOM 再解码」等价；判据是 `EF BB BF` 在字节层是否还在。）

**③ 首行锚定必须考虑 BOM（本轮新增的实测事实）**：凡用 `^CASE` / `^BEGIN` / `^CASE ` 之类**首行锚定**去数条目的，**必须先剥 BOM**，否则**第一条永远数不到**。实测：

| 文件 | 首 6 字节 | 首行 |
|---|---|---|
| `C:\Users\Public\k2ml\ml_all.m` | `25 20 4B 32 20 E5`（`% K2 …`） | **无 BOM** |
| `C:\Users\Public\k2ml\ml_out.log` | `EF BB BF 43 41 53`（`\uFEFFCAS…`） | **有 BOM**，首条 `CASE` 被 BOM 挡在行首之外 |

实证后果：numeric 把 `allmargin` 数成 **6 条**，少的那 1 条正是被 BOM 吃掉的**首条**。
**该规则对 `ml_out.log` 与以后任何 MATLAB `diary` / 重定向产物一律成立。**

- 写文件避免 BOM：`[IO.File]::WriteAllText($p, $s, (New-Object Text.UTF8Encoding($false)))`。
- **不要按「UTF-8 字节数」去分类判可逆**（§5.1 的 `E3 80` 前缀推断只能用于阅读，见 §7）。

---

## 6. 抽验基准：两次独立 raw Buffer 采集互校

基准**不用任何还原文件**，而是**同一条 MATLAB 命令用正确路径独立采集两次**，互校一致才作基准。

**本轮实测**（`refetch_k44`：74 条用例，含 `allmargin` 的「输出参数太多。」；脚本 `run_refetch.mjs`）：

| 项 | 第一次 `k44.*` | 第二次 `k44b.*` |
|---|---|---|
| 退出码 | 0 | 0 |
| stdout 字节数 | 11 073 | 11 073 |
| stdout sha256 | `AAF1853A D9ABAB7D CEB321C5 EE1888DC 27DD4EA7 56D90DBB 9F11BB4A 0C24923F` | **完全相同** |
| 严格 UTF-8 解码 | OK | OK |
| `U+FFFD` 计数 | 0 | 0 |
| `?` 计数 | 0 | 0 |
| 用例数 / `IDERR` 行数 | 74 / 74 | 74 / 74 |
| 耗时 | 17.4 s | 17.4 s |

⇒ **三合一全部通过，且两次逐字节相同 ⇒ 该路径可信，作基准**（`k44.stdout.bin` / `k44b.stdout.bin` 留档互校）。
若两次不一致：**先查采集链稳定性**（进程是否被杀、是否有随机/计时用例），**不进入规范定稿**。

> **两次互校证明的是「稳定」，不是「正确」。** 一个确定性的转码错误两次会错得一模一样、字节也完全相同
> （本轮 `k44`/`k44b` 就是最好的例子：如果采集脚本本身写错，两次照样 100% 一致）。
> 「正确」由另外三条保证：**§3 的 hex（三字节 UTF-8 形状）+ §1 的 fatal 解码（解不动就抛）+ `identifier` 是 ASCII（不受编码影响）**。
> 不要让后人误读成「跑两次一致 ⇒ 基准可信」。

**与可读参考的语义对照**（只做人读，不做字节相等）：`.tmp\k2probe\ml_errs_fixed.txt` vs 上述基准 ——
id 对齐 **74/74**、逐字完全一致 **0 条**、语义/结构一致（参考是基准的**子序列**）**74 条**、
实质矛盾 **0 条**、其中尾部被截断 **39 条**。
⇒ 可逆还原在「分类/定性质」层面够用（numeric 据此分 6a/6b/K44 的结论未被推翻），**字符级不可信**。

---

## 7. 推断值 ≠ 证据

`ml_errs_fixed.txt` 里的 109 处墓碑，**可以**按「`E3 80` + 墓碑」这个前缀去推断原字
（满足该前缀的全角标点只有 `。`、`」`、`、` 等少数几个）。但：

- **同一前缀存在多候选**（`E3 80 82`=`。`、`E3 80 8D`=`」`、`E3 80 81`=`、`），**无法唯一确定**；
- 因此：**推断仅供阅读，不参与对拍、不进结论表、不作引用来源**；
- 结论表里只许出现两种值：**① 直取基准值；② 「不可恢复」**。不允许写「推断为 X」。

本轮的结论（§9 的分桶）依据的是直取的 `err.identifier`（ASCII）与直取 message，**不是任何推断值**。

---

## 8. 乱码识别特征与自查命令

**特征字符**（UTF-8 被 GBK 解后的高频产物）：`鏉 鍒 閺 锛 棰 戝 涓 鏂 鐨 鍜 蹇 銆 锟 缁 鍙 鏁 鐢 閿 欒 浣 跨 敤`，
以及成对的墓碑 `??` / `锛?` / `��`。

```powershell
$bad = '鏉','鍒','閺','锛','棰','戝','锟','閿','欒','浣','跨','鐢','鏂','鐨','鍜','蹇','缁','鍙','鏁','涓'
Get-ChildItem -Recurse -Include *.md,*.log,*.txt -File |
  Where-Object { $_.FullName -notlike '*third_party*' } |
  Select-String -Pattern ($bad -join '|') |
  Select-Object -First 50 Path,LineNumber,Line
```

```js
// 判「合法 UTF-8 但内容被烫过」
const raw = readFileSync(p);
const ok  = (() => { try { new TextDecoder('utf-8', { fatal: true }).decode(raw); return true; } catch { return false; } })();
const text = new TextDecoder('utf-8').decode(raw);
const fffd = (text.match(/\uFFFD/g) || []).length;
const q    = (text.match(/\?/g) || []).length;
// ok === true && (fffd > 0 || q > 0 || /鏉|鍒|閺|锛/.test(text)) ⇒ 合法 UTF-8，但内容已被烫过（§10.2）
```

**误报提示**：`绗`、`杈` 等字在正常中文里也可能出现；本文档自身也含少量故意引用的 `U+FFFD`。
判据仍是「上下文 + hex」，不要只凭单个字。

---

## 9. 控制台显示假象：判据只能是 hex

- **本任务同一批工作里的真实案例（app-ide-lead，2026-12-07）**：
  `tests/toolbox_cases/control.json` 里 `allmargin` 的 `note` 字段在 PowerShell 里显示成
  `鏈�椤圭洰杩斿洖…`，当场被判为「json 被污染」。改用码点核对：

  ```text
  U+672C U+9879 U+76EE U+8FD4 U+56DE …   =   本项目返回 …
  U+FFFD = 0    lone surrogate = 0
  ```

  **数据完全正确，只是被 936 控制台显示坏了。** 这是本项目最容易误判的一类「事故」：
  显示层坏了、数据层没坏，若据此去"修数据"，会把好的改成坏的。

- 本机 `[Console]::OutputEncoding` = `gb2312`（代码页 936）；
- 它会把**正确的 UTF-8** 显示成乱码。本任务执行时的另一处真实观测（工具输出原文）：

```text
"workdir": "F:\\杞浠跺紑鍙慭\TensorLab\\.tmp\\k2probe\\refetch",
```

`F:\杞浠跺紑鍙慭\TensorLab` 就是 `F:\软件开发\TensorLab` —— JSON 按 UTF-8 写出、内容完全正确，
**只是被 936 控制台显示坏了**。

- 因此：**引用 MATLAB 文本时必须附 hex 或附「用 UTF-8 读」的原文**，不要贴控制台观感；
- 同一个控制台、两种结果，取决于走哪条输出路径（本轮 `probe_zh` 的 stdout 在 936 控制台显示正常，而 `F:\软件开发` 被显示成 `F:\杞浠跺紑鍙慭`）——这说明 936 显示**不可作为任何判据**。

---

## 10. `message` 的可比性限制：只能按 `identifier` + 语义比对

- MATLAB 的本地化会**换引号形态**（如 `「」` ↔ 半角 `"`、全角/半角括号），同一 `identifier` 在不同版本/语言下 `message` 可能逐字不同；
- 因此跨批对照固定口径：

1. **主键 = `err.identifier`**（ASCII，不受编码影响、不受本地化影响）；
2. `message` 只做**语义比对**（人读/关键词），不做字符串相等断言；
3. 需要机器比对时，先用 §5/§6 的判据确认文本无损，再比 `identifier` + 关键参数名。

74 条重取的 `identifier` 全表见 `.tmp/k2probe/refetch/k44.hex.md`（含每条 hex 首部与 GBK 反解对照）。

### 10.1 断点定位：`tests/toolbox_compare.mjs` 采集链逐段核查（本轮核心增量）

**结论：断点在 `tests/toolbox_compare.mjs:496` 给 `run()` 显式传的 `"gbk"`**，
它让 `:367` 的 `TextDecoder("gbk")` 去解 MATLAB 的 **UTF-8** 字节。
**这不是无害的历史参数——MATLAB 侧 `.m` 是会打中文 `err.message` 的**（`:263`）。

| # | 环节 | 位置 | 做法 | 判定 |
|---|---|---|---|---|
| 1 | 取 stdout | `:357-361` | `openSync(logPath,'w')` + `spawnSync(..., stdio:['ignore',fd,fd])`（stdout/stderr 合并同一 fd） | ✅ **文件句柄直写原始字节，无编码参数、不转码** |
| 2 | 读回 | `:366` | `readFileSync(logPath)` → Buffer | ✅ 字节 |
| 3 | 解码 | `:367` | `new TextDecoder(encoding).decode(raw)`，`run()` 默认 `encoding="utf8"`（`:350`） | ✅ 默认正确 |
| 4 | **MATLAB 调用点** | **`:491-497`** | `run(matlabExe, [...], label, 2h, `**`"gbk"`**`)` | ❌ **断点：显式传 `"gbk"`** |
| 5 | 归档写盘 | `:369-373` | `appendFileSync(archiveLogPath, ... + stdout, "utf8")` | ✅ 写法正确，但**写的已是第 4 步解坏的字符串** |
| 6 | 解析 | `:311+` `parseOutput` | 按行 `startsWith("ERR ")` → `parts.slice(2).join(" ")` | ⚠️ 解析的也是坏字符串；`identifier` 是 ASCII 故不影响 |
| 7 | 报告写盘 | `:755-756` | `writeFileSync(reportPath, md, "utf8")` / `results.json` | ✅ 写法正确，坏数据被原样继承 |

> TL 侧调用（`:424` 主写、`:448` 逐例重试）**没有传 encoding，走默认 `"utf8"`** —— TL 输出是 UTF-8，正确。
> 同一份 runner 里 **TL 侧对、MATLAB 侧错**。

**决定性对照（同一次运行、同一行 ERR，两份日志两种结果）**：

| 文件 | 产生方式 | 同一行 `convn-abnormal-6` 的中文 |
|---|---|---|
| `target/toolbox-tests/last-run.log` | spawn **fd 直写原始字节** | `SHAPE 必须为 'full'、'same' 或 'valid'。` ✅ |
| `target/toolbox-tests/last-run-20261207-051034.log` | `TextDecoder('gbk')` 解出字符串后 `appendFileSync(..., "utf8")` | `SHAPE 蹇呴』涓? 'full'銆?'same' 鎴? 'valid'銆?` ❌ |

乱码行 hex 片段：`… 53 48 41 50 45 20 E8 B9 87 …`（`E8 B9 87` = UTF-8 编码的 `蹇`，即「乱码字符的 UTF-8」）。

**可检特征落地**（r7 要求）：

- **`Buffer.toString()` 在 `tests/toolbox_compare.mjs` 里一处都没有**（`\.toString\(` 正则实测 **0 命中**；`Date.toISOString()` 不匹配该正则）；
- 所以「解码成字符串 → 再编码回去」的唯一组合就是 **`:367` decode → `:371` re-encode**；
- **计数实证（同一轮产物）**：

| 文件 | 字节 | ERR 行 | `?` | `U+FFFD` |
|---|---:|---:|---:|---:|
| `last-run.log`（fd 直写字节，未过解码） | 48 987 | 17 | **0** | **0** |
| `last-run-20261207-051034.log`（gbk 解后重编码写入） | 229 331 | 27 | **0** | **24** |

  ⇒ 原始字节文件墓碑 **0**，过了 `:367` 一次就有 **24 个墓碑**。**丢字节的层就是这一步。**
- **non-fatal 检查**：`:367` 的 `TextDecoder` 只传了 `encoding`，**未传 `{ fatal: true }`** ⇒ 该处属 §1 禁止的静默替换，
  其后的数据（归档日志、报告）**已不可逆**，这一点一并指出。

**溯源与处置**：

- `git log -S'"gbk"' -- tests/toolbox_compare.mjs` → **`a307cad`**（`release: TensorLab 0.3.0 - MATLAB R2026a UI + script debugger`），属历史参数；
- 影响面：今日**不影响任何数值结论**（`V`/`D`/`CASE`/`ERR` 的 `identifier` 全 ASCII，GBK 解 ASCII 与 UTF-8 同结果），
  受影响的是报告/归档日志里 `err.message` 的人类可读文本；
- **处置未执行**：把 `:496` 的 `"gbk"` 改成 `"utf8"`（并按 §1 补 `{fatal:true}`）属**度量/口径变更**，已报 leader 待批，**本任务未改代码**。

**已排除项**：

| 已排除 | 证据 |
|---|---|
| MATLAB 写入侧 | §3.1 hex；`ml_out.log` 严格 UTF-8 解码通过 |
| cmd / 文件句柄重定向 | §2.3 三条实测；`:357-361` 就是 fd 直写 |
| `parseOutput` / 报告 `writeFile` | `:311` 只做 `startsWith`+`split`；`:755-756` 显式 `"utf8"` |
| TL 侧采集 | `:424/:448` 未传 encoding → 默认 utf8 |
| 杀毒 / 磁盘 | 与本问题无关（见 `docs/review/2026-12-07-gates-rest-mixed-tree.md`） |

**仍未定性**：numeric 的 K2 探针脚手架（产出 `.tmp/k2probe/ml_all.m` 与 `ml_out.log` 的那段命令）**没有留档**，
无法逐行指认其采集代码。可确定它同样在「解一次再写」的链条上：

1. `ml_all.m` 第 4 行注释 `% 鐢?tests/toolbox_compare.mjs 鐢熸垚锛岃鍕挎墜鏀?` 对应 runner `:271` 的
   `% 由 tests/toolbox_compare.mjs 生成，请勿手改`（runner 用 `"utf8"` 写，正常；numeric 脚手架里这句被烫过）；
2. `ml_out.log`（111 887 B）严格 UTF-8 解码通过，但 `ERR` 行内容已是 `杈撳嚭鍙傛暟澶?澶氥??`（hex `E6 9D 88 E6 92 B3 …`）——
   与上面归档日志**同一形态**；
3. 另有第三种损坏：`ml_errs.txt` 里 ASCII 长消息在 136 字符处被截断（`d2d-normal-1` 尾部只剩 `… "help d2dOptions" for mo`），
   说明该脚手架还有一处**定长截断**，与本编码问题独立。

### 10.2 附带发现（转 TRIAGE，不属编码问题）——**数字已按 2026-12-07 定稿口径更新**

同一批重取拿到 74 条「MATLAB 报错、TL 照算出值」的 `identifier`。**但这 74 条建立在 01:23 版用例输入上**，
而当前用例集已有 22 条输入变更（见 `docs/review/2026-12-07-case-set-drift.md`），故本节给**两套数**，并写清哪套是当前有效：

**A. 旧版（01:23 输入）的拆法**
- **用例侧契约不符（⑥a）= 30**：`tl_testobj_*` 13（`MATLAB:UndefinedFunction`）+ `sortrowsc` 5（**未文档化的 built-in**）+
  `stft` 7（旧位置参数契约，属 V2.0/signal）+ `allmargin` 5（旧多输出契约，属 V2.0/control）；**6b = 0**（74 条里没有一条 license/toolbox 缺失文案）。
  > `sortrowsc` 的确切性质（`which -all` 实测）：`built-in (toolbox\matlab\datafun\sortrowsc)` **＋ 12 个类方法**。
  > 它不是"内部私有函数"那样完全无对外契约，而是**未文档化的 built-in**——所以「TL 实现的签名与之不同」**不构成缺陷**，
  > 但也不能据此要求 TL 去对齐一个未文档化接口。**判因仍为 6a（用例侧），归属：不做实现对齐。**
- **实现侧（③ K44 输入侧）= 44**：`d2c 5`、`d2d 5`、`kalman 5`、`kaiserord 5`、`mle 5`、`optimget 4`、`findpeaks 2`、
  `anova1 1`、`convn 1`、`imcrop 1`、`kaiser 1`、`rectwin 1`、`dct 1`、`idct 1`、`zscore 1`、`kruskalwallis 1`。
- 校验：30 + 44 = **74** ✔

**B. 当前版（按当前 32 个 json 重取，raw Buffer + fatal）—— 这才是当前有效口径**

| 项 | 条数 | 依据 |
|---|---:|---|
| 仍报错，且 identifier+message 与旧版**逐字一致** | **51** | `cur.idmsg.tsv` / `k44_v2_diff.md` |
| └ 其中 ⑥a | 30 | 上表 A 的 30 条全部在内，逐字一致 ⇒ **`6a = 30` 不变** |
| └ 其中 ③ K44 输入侧**仍报错** | **21** | 51 − 30 |
| MATLAB **不再报错**（旧输入已失效） | **23** | 22 条由用例输入变更解释 + 1 条 `kalman-normal-3` 未定性 |

> **口径定稿（leader 2026-12-07 10:03 裁决，旧「44」作废）**：
> **`74(01:23) = 30(6a，逐字不变) + 22(用例输入过时，已失效) + 1(kalman 未定性，不进计数) + 21(当前仍报错的 K44 输入侧)`**
> **定性一句话：报错文本没有漂、漂的是「哪些用例会报错」；22 条是用例侧过时，不是实现退步。**

**C. `allmargin` 这条要单独说清（判因 / 归属正交）**
- 探针（`.tmp/k2probe/refetch/probe_allmargin.m`）实测 R2026a `nargout('allmargin') = 1`，单输出是 **struct**，
  字段 `GainMargin, GMFrequency, PhaseMargin, PMFrequency, DelayMargin, DMFrequency, Stable`；
  `[a,b,c,d]=allmargin(sys)` 一律 `MATLAB:TooManyOutputs` ⇒ 用例写的是**旧版多输出契约**。
- **判因 = ⑥a（用例侧契约不符）**；**归属 = V2.0**（`toolbox/control` 未实现 R2026a 的 struct 返回，属独立的 L7 契约缺口）。
  **两者正交，不存在「既然归 V2.0 就不算 6a」这种推理**。同理 `optimget` 4 条：**判因 = 实现侧**（TL 对不存在的选项名
  静默回退，MATLAB 报 `MATLAB:optimget:InvalidPropName`），**归属 = V2.0**。

**D. 判因纪律（本节新增的硬规矩）**
> **判因必须落在「用例声明（`compare` / `nargout`）+ 用例类别字段（normal / boundary / abnormal）」上，
> 不得落在「它落在哪个 status 桶」上。**

`status`（`ML_ERR_ONLY` 等）是**结果**，用例声明是**原因**；用结果反推原因是循环论证。
**本轮反面案例（真实发生）**：曾用「它落在 `ML_ERR_ONLY` 桶 ⇒ 是数值型问题 ⇒ 归 6a」推 `allmargin`，
方向对了但**理由是错的**——正确理由是 `compare` 声明了 4 个输出而 R2026a `nargout=1`；同一条错误推理
若用在 `optimget` 上就会把它误判成「用例契约不符」，而它实际是**实现侧静默回退**。

**E. 两个「46」不是同一件事（引用时必须标清来源）**
- `triage.tsv` 侧的 **46** = `MATCH + VALUE_DIFF + SHAPE_DIFF` 的合计切法；
- numeric 桶③ 的 **46** = 归 K44 族的条数（输入校验缺失 44 + 该给空却给值 2）。
两者数字相同、含义不同，**不得互引**。

**F. 两个分母的算式（`360` 与 `74` 同源于 438 全集，是同一批的两种切法）**
- `438 = 240(MATCH) + 32(VALUE_DIFF) + 14(SHAPE_DIFF) + 74(ML_ERR_ONLY) + 78(TL_ERR)`；
- `360 = 438 − 78 = 240 + 32 + 14 + 74`；
- ⇒ **`360` 与 `74` 不是两个独立数据集**，`74` 是 `360` 的子集；把 `44/74` 当 `44/360` 会把实现侧修复率算错约 5 倍。
- 六桶侧 `360 = 240 + 12 + 46 + 0 + 32 + 30`（桶③ 51→46，总和仍 360）。

> 详细逐条对照与复现命令：`docs/review/2026-12-07-k44-refetch-current.md`、`docs/review/2026-12-07-case-set-drift.md`。

---

## 11. 复现清单（全部脚本已落盘）

目录 `F:\软件开发\TensorLab\.tmp\k2probe\refetch\`：

| 文件 | 作用 |
|---|---|
| `build_refetch.mjs` | 从 `triage.tsv` 取 `ML_ERR_ONLY` 74 条 → 从 `ml_all.m` 抽同源用例块 → 生成只打 `identifier`+`message` 的 `.m` |
| `refetch_k44.m` | 生成物（74 个用例块，`catch` 改为 `IDERR\|id\|identifier\|message`） |
| `run_refetch.mjs` | **正确采集**：`spawnSync` + `encoding:null` + `TextDecoder('utf-8',{fatal:true})`，落盘 `*.stdout.bin`/`*.stderr.bin`/`*.summary.json` |
| `k44.*` / `k44b.*` | 两次独立采集（各 11 073 B stdout、0 B stderr、sha256 相同） |
| `k44.idmsg.tsv` | 74 条 `identifier`+`message` |
| `k44.hex.md` | 74 条 hex 首部 + GBK 反解对照（`hex_samples.mjs` 生成） |
| `xcheck.mjs` / `xcheck.md` | 与 `ml_errs_fixed.txt` 的语义对照（§6） |
| `probe_allmargin.m` | `allmargin` 输出契约探针（§10.2） |
| `wrongpath/probe_zh.m` | 反面例子探针（§3.1 / §4） |
| `wrongpath/A_direct.*` | 正确路径原始字节（stdout 66 B / stderr 95 B） |
| `wrongpath/B_cmd.txt` | cmd `>` 重定向（161 B，**正确 UTF-8**） |
| `wrongpath/C1_ps_redirect.txt` / `C2_ps_star.txt` | PowerShell `>` / `*>`（0 B） |
| `wrongpath/C3_ps_pipe.txt` | PowerShell 管道（582 B，**乱码 + BOM**） |
| `wrongpath/D_utf8.txt` | 读取侧对照（§4.3） |
| `toolbox_m_snapshot.csv` | 跑 MATLAB 前 `toolbox/**/*.m` 全量 529 个文件的 mtime+sha256 快照 |

复跑：

```powershell
& 'D:\Program Files\nodejs\node.exe' .tmp\k2probe\refetch\run_refetch.mjs refetch_k44 (Resolve-Path .tmp\k2probe\refetch) .tmp\k2probe\refetch\k44
```

---

## 12. 一句话清单（贴到任何采集脚本旁边）

1. **解码一律 fatal**（`TextDecoder('utf-8',{fatal:true})` / `UTF8Encoding(false,true)` / `errors='strict'`）——失败就抛，不 catch 继续。
2. **拿 bytes，不拿文本**：`spawnSync` 显式 `encoding: null`，解码只做一次。
3. **重定向不是敌人**：`-batch` 落盘即 UTF-8；但读回要按字节，`Get-Content` 必须带 `-Encoding UTF8`。
4. **不要用 PowerShell 管道接 native 输出**（那才是 936 转码入口）；要落文件直接 `writeFileSync(f, buffer)`。
5. **判据是 hex**：UTF-8 三字节 vs GBK 双字节；控制台显示不作数。
6. **判据**：一般文件**两合一**（往返 `Buffer.compare` 相等 且 `U+FFFD`=0）；MATLAB 错误流**三合一**（再加 `?`=0）。
   `U+FFFD`>0 一票否决；`?`>0 只判「非无损/可读参考」，不判「不可用」。
7. **`?` 是丢字节的墓碑**：可逆还原只能救大意，救不了尾字节 / PUA 码位 / 截断；要真值就重取。
8. **推断值不进结论表**；**主键用 `err.identifier`**，`message` 只做语义比对。
9. **基准只能来自新采数据内部**：两次独立 raw Buffer 采集逐字节一致才可用；还原文件只作人读参考。
