# 两条度量缺陷的实测汇总（2026-12-09 22:2x，platform-eng-lead）

> 本文件由 platform 实算，命令原文内嵌，第三方可直接复算。
> **不含任何被度量对象自身的 sha 在自身内部**（R2）。

---

## 一、TREE_LABEL v2：覆盖改宽 + 变异自检

### 1.1 变异自检（证明指纹不是常数）

Leader 22:13 指出：两次读数相同，既可解释成「树没变」，也可解释成「脚本返回常数」，**输出上无法区分**。故新增 `-SelfTest`：

- 复制真实 `toolbox`（盘上 537 个文件，非仅 `.m`）到临时目录
- 复制 `third_party\runmat` 前 40 个 `*.rs`（排除 `target/`）保持结构
- 各改 **1 个文件 +1 字节**（追加 0x20），要求指纹必须变

| 树 | 文件数 | 受害文件 | fp_before | fp_after | changed |
|---|---:|---|---|---|---|
| m_tree | 537 | `solve.m` | `1f873289bf5a6121842c4f04cc9156ed180c73214a894b7d3afe2320a12f0ec2` | `36cb6e10b934e5c76c321b0df97ad59c50e8eba25d396df40f8c448eadaaca4e` | **True** |
| runmat_tree | 40 | `mod.rs` | `d52db34f64581756949420079cbd6e08864f11f938b20884f11c317a1db2dc51` | `89167b2a69eb71d6a3f18137409eb36ffaf19649978bc3e1b983f9183993a7a4` | **True** |

`MUTATION_PROBE_VERDICT both_changed=True`。证据件 `raw\TREE-LABEL-MUTATION-PROBE-20261209-221505.txt` = **1,076 B**。

### 1.2 覆盖范围改宽

| 项 | v1（作废） | v2 |
|---|---|---|
| toolbox | 只 `*.m` | **除 `target/`、`.git/`、`node_modules/` 外全部文件**（537 个） |
| runmat | 只 `*.rs` ⇒ 改 `Cargo.toml` / `build.rs` / `Cargo.lock` **指纹不动** | **同规则全文件**（3,623 个） |

v2 正式读数（`raw\TREE-LABEL-20261209-221643-v2-allfiles.txt` = 1,088 B）：

```
exe        = bb986306a5732a154d307afdee85ad4931a30773b3aad7c7f3ca8d8330cd79de (180,847,104 B)
m_tree     = 6a1a55f21045512ef72a963fdcf27da23aef517819548b0ac19a30ecc0e13fd5  (537 files)
runmat_tree= 385170818d91625498ea3fe5567f9ec879e8df024910efed696ee94f59787b81  (3623 files)
ts         = 20261209-221643
```

> **v1 读数（`085a4834…5e6` / `21b0244e…3d2`）作废，不得再引。**

### 1.3 m 树指纹走盘上文件，不走 git —— 两面都要写

- **救命面**：`toolbox` 盘上 **529 个 `.m`**，git 只跟踪 **107 个**。指纹走 `Get-ChildItem`（盘上真值）⇒ 那 422 个被改，指纹**照样会动**。若改走 git 索引，422 个的改动将完全不可见。
- **打脸面**：**「被跟踪」不等于「内容可取回」**。529 的三口径求和（本轮实测）：

| 口径 | 数 | 含义 | git 能取回内容 |
|---|---:|---|---|
| tracked | **107** | 已入库 | 能 |
| untracked，未忽略 | **307** | 从未 `add`（`check-ignore spfun.m` exit 1，非忽略） | **不能** |
| untracked，被 `.gitignore` 忽略 | **115** | 连 `add` 都进不去 | **不能（永久）** |
| 合计 | **529** | ✓ 与盘上一致 | **107 / 529 = 20.2%** |

命令原文：
```powershell
git ls-files -- toolbox                                   # 107
git ls-files --others --exclude-standard -- toolbox       # 307 (.m)  / 309 (全部)
git ls-files --others --ignored --exclude-standard -- toolbox # 115 (.m) / 121 (全部)
```

> **→ 新编号 K73：m 树可回取性 107 / 529（20.2%）。逐文件用 `git ls-files --error-unmatch <path>` 判定，禁按目录推定**（`toolbox/image/imnoise.m` tracked=是；`toolbox/ml_sparfun_spfun/spfun.m` tracked=否，同属 toolbox）。

### 1.4 已实际发生一次（不是理论风险）

`spfun.m` 修前 889 B / `0A6F868E…396C7A` **在 git 中不存在**（`git ls-files --error-unmatch` → `pathspec did not match`；`git ls-files -- toolbox/ml_sparfun_spfun` = 0），盘上已被 1,732 B / `91d509b8…AEC65` 覆盖 ⇒ **修前内容已永久丢失**，只剩 sha 清单。

---

## 二、行数口径 sweep：裸 `Get-Content` 的系统性偏差

### 2.1 根因

PS 5.1 `Get-Content` 按 ANSI（本机 GBK）解码 UTF-8。CJK 字符尾字节落在 GBK 前导区（0x81–0xFE）时，把紧跟的 `0x0A` 当作续字节吞掉 ⇒ **行数系统性偏小**，偏差与文件内 CJK 密度成正比。

### 2.2 扫描结果（`docs\`、`docs\review\2026-12-09-final-regate\`、其 `raw\`，`*.md/*.txt/*.tsv`）

**受影响文件 109 个**。最严重几例：

| 文件 | 裸 `(Get-Content).Count` | `-Encoding UTF8` | `ReadAllLines` | LF | 差额 |
|---|---:|---:|---:|---:|---:|
| `docs\kernel-notes.md` | 437 | 1,136 | 1,136 | 1,136 | **−699** |
| `docs\decisions.md` | 210 | 345 | 345 | 345 | −135 |
| `docs\architecture.md` | 126 | 210 | 210 | 210 | −84 |
| `docs\roadmap.md` | 97 | 189 | 189 | 189 | −92 |
| `docs\development.md` | 166 | 277 | 277 | 277 | −111 |
| `FINAL-REPORT.md`（本文件） | 283 | 363 | 363 | 363 | **−80** |
| `raw\toolbox-report_seg28_sparfun.md` | 504 | 535 | 535 | 535 | −31 |
| `raw\gaps.STEP1-2131.md` | 559 | 560 | 560 | 560 | **−1** |

两类边界样本（验证判据本身）：
- `raw\SEG-TABLE-FULL-32.md`：`bare=78 / u8=78 / ReadAllLines=78 / LF=77` ⇒ **尾无换行，`LF = B − 1`**，符合规则。
- `docs\parity-base-matlab.md`：`bare=u8=2728 / LF=2727` ⇒ 全 ASCII，**不触发偏差**（说明该偏差只对 CJK 文件成立）。

### 2.3 本轮成员报数是否受影响

**未发现**：本轮 toolbox（`EVIDENCE.md` LF 434 / `RESULT.md` LF 94 / `K64-K65-K66` LF 73）、numeric（`WHITELIST-19` v2 LF 237）、platform（全部 LF/CR 并列）报的都是 **LF 或 ReadAllLines** 口径，与真值一致。
**风险点在历史文档**：凡过去用 `(Get-Content).Count` 报 `kernel-notes.md` / `decisions.md` / `roadmap.md` 之类行数的地方，数值系统性偏小，**须复算或标「口径不明·不采信」**。

### 2.4 新硬规矩（Leader 22:19 立，本文件照录并执行）

1. 行数**必须同时报 LF 计数**；LF 与编码无关，是唯一不随解码器变的真值。
2. 三数一致性：`A(UTF8) == B(ReadAllLines)`；无尾换行 `LF = B − 1`，有尾换行 `LF = B`；不满足即自检失败。
3. **只给一个数 = 没有数**。未注明 `-Encoding UTF8` 的单值行数，一律复算或标「口径不明·不采信」。
4. 口径 A 完整写法固定为 `(Get-Content -Encoding UTF8).Count`。

> 与「同 size ≠ 内容一致」同族：**都是用一个看起来可信的单值，替代了本该交叉验证的真值。**

---

## 三、`third_party\runmat` 脏状态（实测，与 Leader 口径差异如实列出）

```
HEAD = 64ac33b3f17c0303f08e7453eaf1ce3f78e83131
git status --porcelain | count            = 446
  其中 *.rs                                = 62
  其中 runmat-core|runmat-runtime 路径     = 24
```

Leader 报 **31 个未提交 dirty 文件**；我按全仓 porcelain 得 **446**、按 `.rs` 得 **62**、按 `runmat-core|runmat-runtime` 得 **24**。**三组数字口径不明，均不含「哪 31 个」的清单 ⇒ 以 Leader 提供的路径清单为准，我这边只作量级复核**；不得把 446 当作「31」的反证（不同过滤条件）。

**已确认的硬事实（Leader 逐字 diff，platform 未复算）**：
- `runmat-runtime\src\builtins\common\tensor.rs` 工作树版 42,554 B / `93BACC8BB21824747FD84585C1408C27907015560441B7ECED7B4BA4693C685C`，未提交改动**即 debug-leak 修复本体**（`:10` 引入 `class_name_for_value`；`:260-262`、`:578-580` 把 `{:?}` 换成 `{}` + 类名）。
- `runmat-core\src\session\compile.rs` 的 B1/v2 **只在工作树**，`HEAD` 命中 0。

**硬禁则（即刻生效，platform 确认遵守并写入 FINAL）**：**不得对 `third_party\runmat` 下任何文件执行 `git checkout --` / `git restore` / `git stash`（含 `-p` 与目录级批量）。** 回退它 = 静默撤销一单已验收修复且无人收到报错。需要「干净基线」时用**快照副本 + 独立临时检出**。

---

## 四、由此得出的结论句（进 FINAL）

> **可验收物 ≠ 可从版本库重建的物。**
> 冻结 exe `BB986306…79DE`（180,847,104 B / 08:44:36.129）**无法由 `HEAD=64ac33b` 重建**：`tensor.rs` 的 mtime 是 **2026-12-07 19:55:39**，早于构建 1 天多，其未提交改动**极可能已编进 exe**（**推断，未实测**）。同理 `toolbox` 侧 422/529 的 `.m` 不在版本控制内。
> ⇒ 本轮所有「通过」绑定的都是**盘上那一份物**，不是仓库那一份；能证明「这一份是什么」的只有**冻结三元组 + 树指纹快照**。
