# 裁决 A 复跑：待执行命令清单（**只写命令与判据，不预写任何结果数字**）

> 用途：等 Leader 放行后按本清单逐条执行，执行时把**实测输出**填进 `docs/review/2026-12-07-ruling-A-matlabfalse-skip.md` 的「复跑结果」节。
> 本文件**不含任何预期结果值**。若将来发现某行被写入了数字，那一定是执行后回填，不是预设。
> 状态：**未执行**（2026-12-08 06:06 按 Leader 指令编写，等待放行）。

## 0. 前置闸（三条同时成立才允许起跑，缺一条即停）

| # | 条件 | 如何确认 |
|---:|---|---|
| G1 | 合并构建完成，且**出口层验收通过**（CLI / MCP 双向字节一致） | Leader 告知 + 对应验收单 completed |
| G2 | `TL-FULL-FROZEN-RERUN` 的 blocker **清零**（现登记 4 条：`TL-L5-DEBUG-STRING-LEAK` / `TL-OPTIMSET-IMPL` / `TL-EXE-ACCEPT-PRINTFG` / `TL-L5-RUN-PATH-STALE-SLOT`） | `view_task` 看 blocker 列表为空 |
| G3 | Leader **单独发一句"可以跑"** | 以消息为准，不以"看起来构建完了"推断 |

> 未过闸就起跑的后果：出口层变更会改逐字比对 stdout 的用例结果 ⇒ 该轮数字**当场作废**，并重犯"绑旧 exe 的结论"那类事故。**宁可等。**

## 1. 起跑前环境检查（每条都留输出）

> **占位符**：文中 `<stamp>` / `<本轮归档目录>` 执行时必须换成真实值。cmd 会把 `<` `>` 当重定向符 ⇒ **绝不可把带尖括号的原文直接粘进命令行**。

```bat
rem E1 一次只允许一个 cargo：确认没有并发编译
tasklist /FI "IMAGENAME eq cargo.exe"
tasklist /FI "IMAGENAME eq rustc.exe"

rem E2 被测 exe 三元组（跑前一次，跑后必须再取一次并逐字段比对）
node tools\analysis\triplet.cjs target\debug\tensorlab.exe
```

判据：
- E1 必须无 cargo/rustc 进程（runner 会拉起 `tensorlab.exe`，与 link 抢内存）。
- E2 记录 `bytes / lines(口径B) / sha256(全 64 位) / mtime`（**exe 是二进制，只认 bytes / sha256 / mtime，`lines` 一栏无意义、不要引用**）。**跑前跑后 sha 与 mtime 必须一字不差**；变了说明期间被重编，该轮作废。
- 旧基线 exe（本轮**对照用**，不再作为被测）：`A9E30D4203BF496A8DA626E7C9A90F325AFE5EDD59C5D6B09F660E458D34D6EE`（180,701,184 B / mtime 2026-12-07 18:23:54）。报告里**必须两个 exe 并列**，不得写成"同一 exe"。

## 2. 步骤 S1：88 条主跑（含 64 条回归的 (d) 组）

```bat
node tests\toolbox_compare.mjs --only-fn "allmargin,kalman,maxNumCompThreads,imnoise,btri,ga,particleswarm,patternsearch,simulannealbnd,istft,pspectrum,stft" --timeout 60
```

起跑后立刻记录该轮的运行戳（`target/toolbox-tests/` 下的 `tl-<stamp>/`、`last-run-<stamp>.log`、`results.json`），后续每步都绑这个戳。

判据（全部要贴实测输出）：
- `results.json` 条数 = 分母 **88**（12 函数 × 7~8 条；分母不换）。
- 八桶（PASS / FAIL / WARN / KNOWN / KNOWN-CASE / SKIP / TIMEOUT / CRASH）**求和 = 88**，否则视为分桶异常，先查再说。
- `matlab:false` 的 `normal+boundary` 段必须**逐条**可列（这是裁决 A 的暴露面）；其 verdict **只允许报实测值**，不得出现"上界被当成实测"的表述。
- TIMEOUT 与 CRASH **分列报**，不得并入 FAIL。

## 3. 步骤 S2：分桶与 matlab:false 段核算

```bat
node tools\analysis\rulingA_verify.cjs target\toolbox-tests\results.json
```

判据：
- 打印「八桶求和 = N（= 分母，OK）」必须出现 OK；出现「≠ 分母」或「未登记桶」⇒ 停，先定位。
- 「matlab:false 段出现 WARN 的条目」逐条核对：**每一条都必须是** `kind=abnormal` 且 `tl.ok=true` 且 detail 含「TensorLab 接受了越界输入」。
- 「matlab:false 段出现 FAIL 的条目」必须为 0；若不是 0，把每条 id + detail 原文照抄进报告，**不许改判、不许降级成 WARN/KNOWN**。

## 4. 步骤 S3：`PASS` 桶语义复核（换 exe 后**必须重做**，不许沿用旧口径）

```bat
node tools\analysis\rulingA_pass_bucket.cjs docs\review\<本轮归档目录>\results-<stamp>.json
```

判据：
- 输出里每个桶的 `kind` / `tl.ok` / `c.matlab` / `ml` 分布必须**重新读一遍**：换 exe 可能改变 `tl.ok` 分布，旧口径不得沿用。
- 若 `PASS` 桶出现 **`ml` 存在**（`present(...)`）的条目 ⇒ 说明这批真的做了 MATLAB 对拍，报告里"本子集零对拍"这句话**必须改写**，且要逐条列出这些 id。
- 若 `PASS` 桶全是 `abnormal` + `tl.ok=false` + `matlab=false` + `ml=undefined` ⇒ 维持既有结论：「`PASS N` 的语义是按用例预期报错，不是数值对拍通过」，并注明这是**实测复现**而非沿用上一轮。
- 无论哪种情形，**都不改 runner、不改判这 18 类条目**（属待裁遗留，V2.0 由用户定）。

## 5. 步骤 S4：三组对照 (a)(b)(c)

### (a) `matlab:false` + TL 报错 ⇒ 必须 SKIP

```bat
node tests\toolbox_compare.mjs --only-fn "simulannealbnd" --timeout 60
```

判据：
- 目标用例 `simulannealbnd-boundary-4`（上轮该条 TL 报 `Not enough input arguments.`）：verdict 必须 = `SKIP`，且 detail 含「无 MATLAB 对照（matlab:false），报错不可判对错」。
- **K2/K21 内核限制前置优先**：若该条 verdict = `KNOWN`（命中内核限制）⇒ 该条不能用来验 SKIP，改用 `simulannealbnd-normal-1`，并在报告里**写明替换理由**。
- 若该条 verdict = `FAIL` ⇒ 裁决 A 的修复回归，立即停并报 Leader（不改判、不改用例）。

### (b) `matlab:true` + TL 报错 ⇒ 仍 FAIL／WARN（**默认仍是「未动态验证」**）

判据：
- 先查本轮 88 条里是否存在 `matlab === true` 的条目：本子集 12 函数**均为 `matlab:false`**，正常情况下**不存在**⇒ (b) 仍写「**未动态验证**」，**不打 ✅、不写"等价于已验证"**。
- 只剩一条升级路径：复跑中**自然冒出**一条 `matlab:true` 且 `tl.ok=false` 的用例（不得为此改任何 json 的 `matlab` 标志——那是改尺子）。若真冒出，则核其 verdict 是否仍为 `FAIL`/`WARN`（不得落 `SKIP`），并把 id + detail 原文贴进报告。
- 若有人提议"临时改一条 json 试一下"⇒ 需用户批准，**本清单不包含该动作**。

### (c) `matlab:false` 段不得落 WARN（abnormal 且 `tl.ok=true` 的那 6 类除外）

判据：
- 逐条核 `matlab:false` 段的 WARN：只允许「TensorLab 接受了越界输入（未报错）」这一形态（`kind=abnormal` + `tl.ok=true`）。
- **不得出现** detail 含「双方均报错」的条目：该形态要求 `c.matlab && ml && !ml.ok`，`matlab:false` 结构上不可达；出现即说明判定链被改坏。

## 6. 步骤 S5：归档与三元组申报（这一步不做，等于白跑）

```bat
rem A1 归档（原始机器产物，只复制不改写）
copy target\toolbox-tests\results.json      docs\review\<本轮归档目录>\results-<stamp>.json
copy target\toolbox-tests\report*.md        docs\review\<本轮归档目录>\
copy target\toolbox-tests\last-run-<stamp>.log docs\review\<本轮归档目录>\

rem A2 分析输出一并落盘（供后人复核，不靠记忆）
node tools\analysis\rulingA_verify.cjs    docs\review\<本轮归档目录>\results-<stamp>.json > docs\review\<本轮归档目录>\verify-<stamp>.log
node tools\analysis\rulingA_pass_bucket.cjs docs\review\<本轮归档目录>\results-<stamp>.json > docs\review\<本轮归档目录>\pass-bucket-<stamp>.log

rem A3 三元组（bytes / lines(口径B) / sha256 全 64 位 / mtime）
rem    注意：cmd 不展开通配符，必须逐个列出文件名（不要写 *）
node tools\analysis\triplet.cjs docs\review\<本轮归档目录>\results-<stamp>.json docs\review\<本轮归档目录>\verify-<stamp>.log docs\review\<本轮归档目录>\pass-bucket-<stamp>.log docs\review\<本轮归档目录>\report-<stamp>.md
```

判据：
- `target/` 会被 `cargo clean` 扫掉 ⇒ **权威产物必须复制到 `docs/`**，否则等于没留证。
- sha 一律从 `triplet.cjs` 输出**贴全 64 位**，禁止手抄、禁止断字（断字只允许口头复述）。
- 报告追加「复跑结果」节，登记**新三元组**；上一版 sha 标注 `superseded`，**两份并存不删**。
- 引用任何结论时**必须绑 sha**（否则读者不知道该看哪一版）。

## 7. 红线（违反任一条，该轮数字作废）

1. **禁写"修复了 N 个失败"**、禁写"FAIL 从 X 变成 Y 是改动的功劳"（除能逐条归因的单条，且须给 id 与 detail）。
2. **禁把上界当实测**：`SKIP` 只报实测值；`64` 只能作为暴露面上界出现，且必须同时给出实测转桶数。
3. **禁把两个 exe 写成"同一 exe"**：两个三元组必须并列。
4. 禁改 runner、禁改用例、禁改 tol、禁把 FAIL 降级成 WARN/KNOWN/silent。
5. 通过条件严格为 `PASS ≥ 1 且 SKIP = 0 且 INC = 0`；`0 FAIL` **不构成通过**；`SKIP` ＝ **未校验**。
6. 出口层未验收之前跑出的任何数字，**一律不得引用**。
7. 不碰别人的文件：`gates-semantics.md`、复跑剧本、platform 的 sha 台账登记，以及 `printf_format_g` 那条红（numeric 域）。

## 8. 执行记录（执行时填写；当前为空）

| 步骤 | 状态 | 产出路径 | 备注 |
|---|---|---|---|
| G1–G3 前置闸 | 未执行 | — | 等 Leader 放行 |
| S1 88 条主跑 | 未执行 | — | — |
| S2 分桶核算 | 未执行 | — | — |
| S3 PASS 桶复核 | 未执行 | — | — |
| S4 (a)(b)(c) | 未执行 | — | (b) 默认仍记「未动态验证」 |
| S5 归档+三元组 | 未执行 | — | — |
