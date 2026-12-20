# R13 修复说明（lastwarn.rs 两处）＋ 空值真值实测 ＋ 自洽陷阱留痕

- 时间：2026-12-11 06:42–06:50。**未编译、未开窗**（窗号 `TL_BUILD_R13` 由 Leader 统一排）。
- 对象：`F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\src\builtins\diagnostics\lastwarn.rs`
- `warning.rs` / `mod.rs` **一个字节都没动**（§3 双读回证据）。

---

## 1 空记录形态：真值实测（**我先前写的「1×0」是错的，已改**）

脚本 `ml_empty_char.m`（1,788 B / `EF8C62A1BFD03942B588A1C42E1F0B37AB35626BE446C9187ED685EAE206FD0E`）；
输出 `ml_empty_char.out.txt`（470 B / `CC63A7D5C910AA094930AF149D2197126F22B4423CC8DD0EA59D137089C686CB`）；
stderr **0 B** / `E3B0C442…B855`（空文件 sha）；`EXITCODE=0`；MATLAB `26.1.0.3203278 (R2026a)`。

两态覆盖：**S1 本 session 从未有警告**；**S2 `lastwarn('kept msg','Kept:Id')` 后 `lastwarn('')` 清空**。

| 态 | class | size | numel | isempty | ischar |
|---|---|---|---|---|---|
| **S1**（从未警告） | `char` | **`[0 0]`** | **0** | 1 | 1 |
| **S1b**（同上，双输出） | msg `char` / `[0 0]` / 0 | id `char` / `[0 0]` / 0 | | | |
| **S2**（set 后清空） | `char` | **`[0 0]`** | **0** | 1 | 1 |
| **S2b**（同上，双输出） | msg `char` / `[0 0]` / 0 | id `char` / `[0 0]` / 0 | | | |
| S3 `lastwarn('abc')` | `char` | `[1 3]` | 3 | — | — |
| S4 单参 set 后 id | — | id `char` / `[0 0]` / 0 | | | |
| S5 复合判据 | — | `(numel==0)&&ischar` = **1** | | | |

⇒ **空记录 = 0×0 char，不是 1×0**。Leader 06:41 的质疑成立，我的「1×0」是按「char 行向量」外推的未证推断，已按实测改。
⇒ 非空是 `1×N`（S3），空是 `0×0`；两者**不能用同一个构造函数**（`CharArray::new_row("")` 给的是 `[1,0]`，正是 1×0，是本单最容易写错的一格）。

---

## 2 两处修复（改前 → 改后）

改后文件：**9,209 B / LF 237 / CR 0 / 无 BOM / `7AE8F862B716016F4D2FBEF107311A2B66A2378AC42BCE0F68FDC28202DB5400` / mtime 06:44:03.589**
改前文件：7,670 B / LF 209 / CR 0 / `1ACA2936…F27FB23` / mtime 05:24:52.506

### 2.1 修复 A：记录对元组序（`(identifier, message)`）

| 位置（改后行号） | 改前 | 改后 |
|---|---|---|
| `:26` 导入 | `use runmat_value::Value;` | `use runmat_value::{CharArray, Value};` |
| `:167-174` `normalize_lastwarning` | `Some((message, identifier))` | **`Some((identifier, message))`** ＋ 注释「必须与 `warning.rs` 的 `record_last` 同序」 |
| **`:228`** 解包 | `let (previous_message, previous_identifier) = previous.unwrap_or_default();` | **`let (previous_identifier, previous_message) = previous.unwrap_or_default();`** |

### 2.2 修复 B：输出形态改 char（新增 `char_value`，`:177-187`）

```rust
fn char_value(text: &str) -> Value {
    if text.is_empty() {
        Value::CharArray(
            CharArray::new_with_shape(Vec::new(), vec![0, 0])
                .expect("an empty char shape is always self-consistent"),
        )
    } else {
        Value::CharArray(CharArray::new_row(text))
    }
}
```

输出口（`:231-236`）由 `Value::String(previous_message)` 改为 `char_value(&previous_message)` / `char_value(&previous_identifier)`。
`Value::String(` 在文件里**只剩 1 处**（`text_scalar` 的**入参**接受 `Value::String`），可用 `Value::String(` 计数 = 1 机械复核。

### 2.3 未动的部分（判据）

- `:199-212` 参数/输出计数守卫**逐字未改**（A1/A2 的 identifier 不会变）；
- 文件内**无** `record_last(` 调用、**无** `WarningAction`（记录条件仍只在 `warning.rs:503-505`）；
- 文件头注释补写「`last_warning` 是 `(identifier, message)` 对」与实测空形态来源。

### 2.4 落盘自检（SELFTEST_PASS=True，逐项）

`A` 导入含 CharArray ✓ / `B` 解包 identifier 在前 ✓ / `C` normalize 返 `(identifier,message)` ✓ /
`D` 空值走 `new_with_shape(vec![], vec![0,0])` ✓ / `E` 非空走 `new_row` ✓ / `F` 无 `Value::String(previous…)` ✓ /
`F2` `Value::String(` 仅 1 处 ✓ / `G` 无 `record_last(` ✓ / `H` 无 `WarningAction` ✓ / `I` builtin 函数在 ✓ / `J` 花括号配平 ✓。
四步法：临时件 `lastwarn.rs.r13tmp`（9,209 B / 无 BOM / LF 237 / CR 0）→ 自检 → 刷 mtime 06:44:03.589 → rename。

---

## 3 `warning.rs` 双读回（R22 要求，不是「我没动」）

| 读次 | Length | SHA256 |
|---|---|---|
| BEFORE 读 1 | 58,968 | `839135C528AE84AE6ECFBD968B086A10A609707996050221A3480B5E240A27C3` |
| BEFORE 读 2 | 58,968 | `839135C528AE84AE6ECFBD968B086A10A609707996050221A3480B5E240A27C3` |
| AFTER 读 1（改名后 +300 ms） | 58,968 | `839135C528AE84AE6ECFBD968B086A10A609707996050221A3480B5E240A27C3` |
| AFTER 读 2（再 +300 ms） | 58,968 | `839135C528AE84AE6ECFBD968B086A10A609707996050221A3480B5E240A27C3` |

- `SequenceEqual(BEFORE1, BEFORE2)` = **True**
- `SequenceEqual(BEFORE1, AFTER1)` = **True**
- `SequenceEqual(AFTER1, AFTER2)` = **True**
- mtime 仍 **05:24:51.533**（未被触碰）；`mod.rs` 仍 212 B / 05:24:52.141。

---

## 4 交给 platform 的 META-RULES 一段（自洽陷阱）

**规则名：`SET-GET-SELF-CONSISTENT-ORDER-TRAP`（set 与 get 用同一错序，两错相抵，只测 set→get 必然判通过）**

> 任何「写入端 / 读出端」共享一个有序 pair 的接口，如果两端由同一个人在同一次改动里写，**把两侧的字段顺序同时写反，set→get 的往返测试会 100% 通过**——因为写进去的顺序和读出来的顺序是同一个错误，语义上自洽。这类缺陷唯一暴露面是**第三写入方**（另一个模块直接写该状态）与**外部真值**。
>
> 实例（2026-12-11，`lastwarn` / `WarningManager::last_warning`）：
> - 状态定义侧 `warning.rs:353` 文档与 `:1115-1117` 写入方都是 **`(identifier, message)`**：
>   `fn record_last(&mut self, identifier: &str, message: &str) { self.last_warning = Some((identifier.to_string(), message.to_string())); }`
> - 我的 builtin 侧 `lastwarn.rs`（R12 版）`:200` 按 **`(message, identifier)`** 解包，且 set 路径 `:196` 也按 `(message, identifier)` 写入 ⇒ **set→get 往返自洽**，P4（`lastwarn('set by user','Set:Id')` 再读）**通过且看起来完全正确**。
> - 但警告管线的记录路径走 `record_last`（文档序），于是**只有被记录的格子露馅**：P1（抑制态记录）`msg=[MyPkg:s1] id=[suppressed msg]`、P6（显示态记录）`msg=[D:one] id=[displayed msg]` —— **两格颠倒，P4 对**。
>
> 破法（缺一不可）：①**必须有外部真值**（本例 R2026a `ml_lastwarn_states3.out.txt` S7/S10 原始行）；②断言要**同时覆盖记录路径**，不能只测「我 set 的值能读回来」；③review 时要问「这个 pair 的顺序由谁定义」，并去状态定义处（`record_last`）核对，**不要在消费者内部自证**。
>
> 一句话：**往返一致只能证明「自己和自己一致」，不能证明「和规范一致」。**

---

## 5 L05 判据补一格 N4（Leader 06:41 令）

`gate_lastwarn_cells.m` 追加 **N4**（原有 7 格代码**逐字未改**，已用 6 条 code 各 `count=1` 机械核对）：

```matlab
lastwarn(''); m=lastwarn; y=[(numel(m)==0) && ischar(m), (numel(size(m))==2) && (size(m,1)==0) && (size(m,2)==0)];
```

期望 `CELL|N4|y1=1|y2=1`（R2026a S5=1 / S1 size=`[0 0]`）。
脚本改后：**2,768 B / LF 78 / CR 0 / `82CC3AC3536231ABFA64A0693B96CCB6198CB9EECE27D5EAA612A7F7A3709C77`**（原 2,063 B）。

---

## 6 窗后判据（R13 跑完按此判，不许临场放宽）

1. `CELL|N1..B2` 回到 `[0 1] / [0 0] / [0 1] / [0 1] / [1 1]`（R12 是 `[1 0]/[1 1]/[1 0]/[1 0]/[0 0]`）；
2. `CELL|N4|y1=1|y2=1`；
3. `OUT|P1|msg_len=14|msg=[suppressed msg]|id_len=8|id=[MyPkg:s1]` **逐字命中**（R12 是 `msg_len=1|msg=[MyPkg:s1]|id_len=1|id=[suppressed msg]`）；
4. `OUT|P6|msg=[displayed msg]|id=[D:one]`；`OUT|P4` 仍 `msg=[set by user]|id=[Set:Id]`；`OUT|P2` 的 `id_len=0`；`OUT|P3` 的 `after_*_len=0`；
5. `OUT|P7|THROW|id=MyPkg:e1` + `QUERY|state=[none]` 不回退；
6. `report-warnings` 派生件仍 127 B / `221EF58B…ADCA41`（CRLF 派生，见 R12 报告附录）；
7. A1/A2 EXIT=1 + identifier 不变、MSGLINE 仍为 `8e482484…` / `9a2022be…`；
8. **不许**用 `r12` 锚；必须用 R13 关窗后新采三元组的**同一个 exe**跑全部 8 组探针。

---

## 7 「双守卫未改」的字节级自证（R22，**含对 Leader 行号前提的纠正**）

改前权威件：`docs\review\2026-12-11-l2-l7-lastwarn-wire\patch\stage\lastwarn.rs`
**7,670 B / `1ACA293652D15F2E92AA1BEAB7C6F814EE99B349E6619C1375FF5BC34F27FB23` / mtime 03:36:15.519**
（= R12 落盘那一版，未被覆盖过；改后文件在源码树里）

### 7.1 行号映射纠正

Leader 给的 `old:199-212 ↔ new:210-223` **对不上**：新文件 `fn lastwarn_builtin` 在 **199**（旧在 172），
+11 行花在**文件头注释与 `char_value`**（都在 `fn` 之前），所以 fn 之后的段**没有二次位移**。
真实映射：**守卫段 old `172-185` ↔ new `199-212`**。

| 比较对象 | 行 | Length | SHA256 | Same |
|---|---|---|---|---|
| 守卫段 old（fn + 两个 arity 守卫，14 行） | `172-185` | **487** | `1d0a1bee16f9146ebb9d903c363efd21fe3fbb4c0856f6399433ac6e70b9a86c` | — |
| 守卫段 new | `199-212` | **487** | `1d0a1bee16f9146ebb9d903c363efd21fe3fbb4c0856f6399433ac6e70b9a86c` | **True** |
| old 被点名段（实为输出块） | `199-212` | 355 | `7a9b582f1d2694b32e9759d53f00d22850be429edd55f464213fcb124506ce82` | — |
| new 被点名段 | `210-223` | 531 | `4e9e086ca4ac7fa4a3931b835adc0416dee34b3736b73804a767cc5bf6af2436` | **False** |

`False` 那段**正是本次修复本体**：old `:200` 起是
`let (previous_message, previous_identifier) = …` → `Value::String(previous_message)` … 共 10 行；
new `:210` 起是对应的 char 化输出块。它不是守卫段，所以"应为 True"的对象搞错了，不是证据有问题。

### 7.2 导入行（**本来就该不同**，不适用 Same==True）

| 位置 | Length | SHA256 | 原文 |
|---|---|---|---|
| old `:18` | 25 | `472695e412616588b84532f1861adb47a205582042ab3879923c36421d85c41e` | `use runmat_value::Value;` |
| new `:26` | 38 | `311c8413985cf2fed006a12345718a2ca1bc0549af5502187fe1e7fa90d6ab74` | `use runmat_value::{CharArray, Value};` |

`Same=False` 是**设计使然**（新增 `CharArray` 导入）；这里要给的是「差异被解释」，不是「字节相同」。

---

## 8 N4 改为 R17 派生（.m 只出原始事实，期望由脚本派生）

- `gate_lastwarn_cells.m` 的 N4 **不做断言、不含期望常量**，只打印原始四件：
  `CELL|N4|nclass=%s|n1=%d|n2=%d|nnumel=%d|nischar=%d`
- `_derive_n4.ps1`（2,976 B / LF 47 / CR 0 / `15A6F068C42A198937998A28D24B083CC50A460CE5B7821710C23F3CA1301E1A`）：
  从 `ml_empty_char.out.txt` 的 `S1|` 行**派生** `EXPECT_N`，从探针输出 `CELL|N4|` 行派生 `ACTUAL_N`，
  同批打印 `EXPECT_N=…|ACTUAL_N=…|MATCH=…` + `VERDICT`，并用退出码表达裁决。
- 双向自测（合成输入，只为验 harness，不当作证据）：
  - 错形态 `nclass=string|n1=1|n2=1|nnumel=1|nischar=0` → `EXPECT_N=1|ACTUAL_N=0|MATCH=0|VERDICT|FAIL`、`EXIT=1`；
  - 期望形态 `nclass=char|n1=0|n2=0|nnumel=0|nischar=1` → `EXPECT_N=1|ACTUAL_N=1|MATCH=1|VERDICT|PASS`、`EXIT=0`。
- **指纹变更提醒**：`gate_lastwarn_cells.m` 已从 2,768 B / `82CC3AC3…` 变为
  **3,082 B / LF 82 / CR 0 / `D05CC9A417E4B62E6AFB79A64B39F4D30C1EF43195FDEFDCBB15EA10CA9A04FB`**（N4 重写）；`82CC3AC3` 作废。

## 9 探针脚本位置声明（不构成"改尺子"）

`gate_lastwarn_cells.m`、`_derive_n4.ps1`、`ml_empty_char.m` 全部位于
`docs\review\2026-12-11-l2-l7-lastwarn-wire\`（**不在** `tests\`、`crates\`、`toolbox\`），
不会被 `cargo test` / 门禁自动捡到，只由 `tensorlab run` 显式执行 ⇒ 不改任何被门禁使用的尺子。
`tests\toolbox_cases\lang.json:105-123` 的 7 格**一格未改**（本单只读）。

