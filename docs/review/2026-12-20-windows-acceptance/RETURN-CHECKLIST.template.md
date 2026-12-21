# 回传清单模板（2026-12-20 Windows 验收包）

> 使用方法：复制本文件为 `RETURN-CHECKLIST.<Stamp>.md`，放到本次回传目录
> `acceptance-return\<Stamp>\` 内，逐项勾选并填写。所有路径相对于回传目录根。
> 机器生成的权威文件清单（含字节数与 SHA-256）以 `RETURN-MANIFEST-<Stamp>.txt` 为准；
> 本模板是给人看的对照单，二者应能互相核对。

---

## A. 运行身份（开跑前/跑完后填写，全部来自第 00 步快照，不要手抄云端信息）

| 项 | 值 |
|---|---|
| Stamp（`yyyyMMdd-HHmmss`） |  |
| 机器名 `$env:COMPUTERNAME` |  |
| Windows 用户 `$env:USERNAME` |  |
| RepoRoot（应为 `F:\软件开发\TensorLab` 或实际权威树路径） |  |
| 分支（`git rev-parse --abbrev-ref HEAD`） |  |
| HEAD 完整 SHA（`git rev-parse HEAD`） |  |
| 开跑前 `git status --porcelain` 脏文件数 |  |
| 回传目录绝对路径 |  |
| 开跑时间 / 结束时间 |  |
| 实际执行的命令行（含全部参数） |  |
| 脚本版本（本目录文件或 zip 的来源日期） | 2026-12-20 验收包 |

工具版本（摘自 `00-env-snapshot-<Stamp>.txt`）：

| 工具 | 探测到的绝对路径 | 版本输出 |
|---|---|---|
| git |  |  |
| cargo |  |  |
| rustc |  |  |
| node |  |  |
| MATLAB（必须 `bin\win64\MATLAB.exe`） |  | 产品版本 / `version`（R1 基线为 26.1.0.3203278 R2026a） |
| 浏览器 |  |  |
| PowerShell |  | （应为 5.1.x 或更高；脚本按 5.1 兼容编写） |

---

## B. 逐项回传核对

状态记号：✅ 已回传且打开正常 ｜ ⚠️ 跳过/INCONCLUSIVE（必须在 D 节写原因）｜ ❌ 失败（raw 必须保留）｜ ➖ 本机不适用（需说明）

| # | 步骤 | 预期文件（`<S>` = Stamp） | 状态 | 大小(bytes) | SHA-256（可从 MANIFEST 抄） | 备注/退出码 |
|---|---|---|---|---|---|---|
| 00 | 环境快照 | `00-env-snapshot-<S>.txt` | ☐ |  |  |  |
| 00 | 环境快照 JSON | `00-env-snapshot-<S>.json` | ☐ |  |  |  |
| 00 | git 快照（HEAD/branch/status/diff-stat） | `00-git-snapshot-<S>.txt` | ☐ |  |  |  |
| 00 | 用例 JSON 哈希（runbook §1.3 要求全量逐个） | `00-toolbox-cases-hashes-<S>.txt` | ☐ |  |  | 文件数：____（2026-12-07 基线 32）；control/optimization 历史锚点对照：MATCH / DRIFT / MISSING（圈选，DRIFT 需在 D 节说明） |
| 00 | toolbox .m 字节快照 | `00-toolbox-mbytes-<S>.txt` | ☐ |  |  | fileCount=____ totalBytes=____ |
| 00 | 旧报告留档（若存在） | `00-toolbox-report-preexisting-<S>.md` | ☐ |  |  | 开跑前是否已手工另存：是/否 |
| 01 | `cargo fmt --all -- --check` | `01-fmt-<S>.out.log`、`01-fmt-<S>.err.log` | ☐ |  |  | 退出码：____（0=通过） |
| 02 | `cargo xtask layers` | `02-layers-<S>.out.log`、`02-layers-<S>.err.log` | ☐ |  |  | 退出码：____；边数/栈数实际输出：____ |
| 03 | `cargo test --workspace -j 1` | `03-test-workspace-j1-<S>.out.log`、`03-test-workspace-j1-<S>.err.log` | ☐ |  |  | 退出码：____；test result 行摘要：____ |
| 04a | `cargo build -p tl-cli` | `04a-build-cli-<S>.out.log`、`04a-build-cli-<S>.err.log` | ☐ |  |  | 退出码：____ |
| 04b | exe 冻结日志 | `04b-freeze-<S>.log` | ☐ |  |  |  |
| 04b | exe 身份三元组 JSON | `exe-triple-<S>.json` | ☐ |  |  | SHA-256：____；bytes：____；mtime：____ |
| 04b | 台账行片段（**未自动追加**） | `exe-ledger-row-fragment-<S>.md` | ☐ |  |  | 是否已人工追加 `docs/testing/exe-ledger.md`：是/否/待团队 |
| 05 | 全量对拍控制台 | `05-compare-full-<S>.out.log`、`.err.log` | ☐ |  |  | runner 退出码：____（注意 rc=0 ≠ 全 PASS） |
| 05 | 全量结果 JSON | `05-compare-full/results-<S>.json` | ☐ |  |  | 八桶：PASS__ FAIL__ WARN__ KNOWN__ KNOWN-CASE__ SKIP__ TIMEOUT__ CRASH__（和=分母__） |
| 05 | 全量报告 | `05-compare-full/toolbox-report-<S>.md` | ☐ |  |  |  |
| 05 | 全量 runner 日志/trace | `05-compare-full/last-run-*.log`、`run-trace-*.jsonl`、`run-trace-functions-*.json` | ☐ |  |  |  |
| 05 | 全量 tl 脚本目录 | `05-compare-full/tl-<runnerStamp>/`（整目录） | ☐ |  |  | runnerStamp：____ |
| 05 | 失败态（若有） | `05-compare-full/FAILED-<S>.md`、`run-status-<S>.json` | ☐ |  |  | 无失败时文件不存在属正常，注明即可 |
| 05 | 归档清单 | `05-compare-full/COLLECT-MANIFEST-<S>.txt` | ☐ |  |  |  |
| 06 | lang 对拍控制台 | `06-compare-lang-<S>.out.log`、`.err.log` | ☐ |  |  | runner 退出码：____ |
| 06 | lang 结果/报告/trace | `06-compare-lang/`（与 05 同构的一套） | ☐ |  |  | lang 八桶：PASS__ FAIL__ WARN__ KNOWN__ KNOWN-CASE__ SKIP__ TIMEOUT__ CRASH__（和=分母__） |
| 07 | gui_smoke | `07-gui-smoke-<S>.out.log`、`07-gui-smoke-<S>.err.log` | ☐ |  |  | 退出码：____；汇总行 `N passed, M failed`：____；浏览器：____ |
| 08 | rand 参考值 JSON | `08-rand-ref/rand_states_4x624_<S>.json` | ☐ |  |  | 内含 4 seed × 624；MATLAB 版本字段：____ |
| 08 | rand 参考值 CSV | `08-rand-ref/rand_states_4x624_<S>.csv` | ☐ |  |  | 应为 2496 数据行 + 1 表头；实际行数：____ |
| 08 | rand 摘要 TXT | `08-rand-ref/rand_states_summary_<S>.txt` | ☐ |  |  | 四个 seed 的 ANCHOR/IDX 行是否齐全：是/否；seed0 `ANCHOR_OK=1`：是/否 |
| 08 | MATLAB 控制台 | `08-rand-ref/08-rand-ref-matlab-<S>.out.log`、`.err.log` | ☐ |  |  | 退出码：____；结尾是否有 `RAND_REF_DONE`：是/否 |
| 09 | gates all 控制台 | `09-gates-all-console-<S>.out.log`、`.err.log` | ☐ |  |  | gates 退出码：0 / 1 / 3（圈选） |
| 09 | **§9 要求回传的 gates raw 全文** | `09-P0A-gates-raw-copy-<S>.md` | ☐ |  |  | 必须是 `docs/review/P0A-gates-raw.md` 的**全文复制**（含历史分段，勿截断） |
| 09 | gates 临时日志（若有） | `09-p0a-gates-temp-<S>.log` | ☐ |  |  |  |
| — | 步骤汇总 | `STEP-SUMMARY-<S>.csv` / `.json` / `.md` | ☐ |  |  | 机械总判：PASS / FAIL / INCONCLUSIVE |
| — | 回传清单哈希 | `RETURN-MANIFEST-<S>.txt` | ☐ |  |  |  |
| — | 本模板填写件 | `RETURN-CHECKLIST.<S>.md` | ☐ |  |  |  |

---

## C. 明确不要回传（除非父 Agent/团队另行点名要）

- [ ] `target\artifacts\*.exe`（单颗约 180 MB；需要时只传 `exe-triple` JSON 里指定的冻结副本，并提前确认传输方式）
- [ ] 整个 `target\` 构建目录、`node_modules\`、`.cargo-lock`
- [ ] `target\toolbox-tests\` 中**未被归档**的大体积临时文件（脚本已挑出文本证据；若团队要整目录再单独压缩）
- [ ] 与本次验收无关的个人文件、凭据、`.ssh`/`.npmrc` 等

---

## D. SKIP / INCONCLUSIVE / FAIL 说明（每项一行，不够可加页）

| 步骤 # | 状态 | 直接原因（缺哪个工具/哪个退出码/哪条断言） | 已保留的 raw 路径 | 是否计划用新 Stamp 重跑 |
|---|---|---|---|---|
|  |  |  |  |  |
|  |  |  |  |  |

填写纪律：

1. **缺工具 = SKIP 或 INCONCLUSIVE，不是 PASS**；MATLAB 缺失导致无法同口径对拍时，全量/lang 步骤应为 INCONCLUSIVE，不得用 `--no-matlab` 结果替代。
2. gates 退出码 3 = INCONCLUSIVE（有 SKIP 或 0 个 PASS 或 raw 不健康），照实记录。
3. 任何 FAIL/CRASH/TIMEOUT 的原始日志、`FAILED.md`、`run-status.json`、trace 必须保留；**不得删除失败痕迹后原地重跑**；重跑一律新 Stamp，旧轮加 `superseded-` 前缀。
4. 若脚本本身在 Windows 上无法启动（语法/执行策略报错），保留报错窗口文字或截图，并回传 `00-env-snapshot`（若已生成），不要自行修改脚本口径。

---

## E. 压缩与回传

- 压缩包命名：`tensorlab-acceptance-return-<HOST>-<Stamp>.zip`
  （使用 `-Zip` 参数时自动生成在 `acceptance-return\` 下；手工压缩示例：

  ```powershell
  Compress-Archive -Path ".\acceptance-return\<Stamp>\*" `
    -DestinationPath ".\tensorlab-acceptance-return-$env:COMPUTERNAME-<Stamp>.zip"
  ```

- 回传位置：本次任务对话上传，或父 Agent / 团队指定的接收目录（**以父 Agent 当次给出的路径为准**；云端沙箱的 `/trae/shared/...` 路径在用户 Windows 上不存在，不要写进资源管理器地址栏）。
- 上传后在对话中附一句：Stamp、HEAD、机械总判、FAIL/INC/SKIP 数量、压缩包 SHA-256（可用 `Get-FileHash` 计算）。

压缩包信息：

| 项 | 值 |
|---|---|
| zip 绝对路径 |  |
| zip 字节数 |  |
| zip SHA-256 |  |
| 上传渠道/接收方 |  |
| 上传时间 |  |

---

## F. 真实性声明（勾选后签署）

- [ ] 本次回传的所有 `.log/.txt/.json/.csv/.md` 均为脚本/工具原始输出的复制，**未手工改写、截断或美化**（`RETURN-CHECKLIST` 与 D 节说明文字除外）。
- [ ] 所有失败、跳过、INCONCLUSIVE 均已在 D 节说明，未删除失败产物、未伪造 PASS。
- [ ] 重跑（如有）使用了新 Stamp，旧轮证据保留并标注了 `superseded-`。
- [ ] 未执行 `git add/commit/push`（除非另行获得明确授权）；未修改产品代码。
- [ ] 知悉 `docs/review/P0A-gates-raw.md` 已被 gates 追加新分段（该脚本既有行为），回传的是其全文复制。

签署（机器名/用户/日期）：________________________________
