# 32 段对拍分段总表（toolbox_compare.mjs，MATLAB R2026a 对拍）

生成时间：2026-12-09 21:11:06

## 0. 被测二进制绑定（全程未变，冻结未破）

- `target\debug\tensorlab.exe` = **180,847,104 B（ReadAllBytes）** / mtime **08:44:36.129** / sha256 `bb986306a5732a154d307afdee85ad4931a30773b3aad7c7f3ca8d8330cd79de`
- 32 段全部挂同一 exe；中途未重建、未替换。

## 1. 口径

- 用例总数 3,241 = 32 个 `tests\toolbox_cases\*.json` 全部用例（含 `matlab:false` 与绘图跳过例）。
- `decl` = MATLAB 侧实际对照数（log 原文 `> MATLAB R2026a (N cases)`）。**3,097**，与静态复算 `PRE-RUN-DECLARATION-ADDENDUM-01.md` 一致。
- 八桶分母为 3,241，decl 为 3,097，差 144 = `matlab:false` 例 + 绘图跳过例 + 打崩 MATLAB 的例。
- `MF_PASS` / `MF_WARN` = **无 MATLAB 对照**（报告 mlOut 列为 `N/A`）却分别记 PASS / WARN 的条数，均在 `decl` 之外。
- `acc` = `WARN_SUBTYPE=accepted_invalid`：detail 逐字含「TensorLab 接受了越界输入（未报错）」。**不判红，只求可见**。
- 核算恒等式（Leader 2026-12-09 21:00 裁定为唯一判据）：`passed = decl − failed − warn − known − known_case + MF_WARN + MF_PASS`

## 2. 总表

| 段 | 类别 | 总例 | decl | passed | failed | warn | known | known_case | skipped | MF_PASS | MF_WARN | acc | 恒等式 | 日志 | 段报告 B | 段报告 sha256 | 备注 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 01 | audiovideo | 54 | 54 | 53 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg01_audiovideo.log` | 20122 | `7a362cd16f5d433ba79221f93cf79955242346c22ed317c8b08303f477606118` |  |
| 02 | configtools | 7 | 7 | 2 | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg02_configtools.log` | 7061 | `6fafbf63f77f7ace0f1f8af56624d1834510ee7d5238ba8f9530435dbb24eb14` |  |
| 03 | control | 220 | 171 | 143 | 4 | 34 | 0 | 4 | 35 | 11 | 3 | 14 | MATCH | `COMPARE_seg03_control.log` | 51828 | `9b1bbdf7dd07ebd541eee42779ae8fc6adbdc5bab3f1d04fd39000c887ad8acf` | seg03：「PASSED_LE_DECLARED」首跑因我传动 206 未减绘图跳过 35 而 FAIL，修正 171 后 PASS（见 PRE-RUN-DECLARATION-ADDENDUM-01） |
| 04 | datafun | 166 | 166 | 159 | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 2 | MATCH | `COMPARE_seg04_datafun.log` | 42252 | `1cb54feb5cdaa11d53fb85464f5d18c42d9c4f90ffcf8db46b586faf004be85d` |  |
| 05 | datatypes | 77 | 77 | 77 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg05_datatypes.log` | 19572 | `78fcd1b9dd4595b865e9954a138f3fa4ed53ae080a9a28d70c89309e88709ab3` |  |
| 06 | elfun | 200 | 200 | 200 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg06_elfun.log` | 47607 | `39e432c42a5d4861f87aa03384e88dbf8e0d30378f08a3de757290dcf6d291f8` |  |
| 07 | elmat | 126 | 119 | 121 | 0 | 0 | 0 | 0 | 5 | 2 | 0 | 0 | MATCH | `COMPARE_seg07_elmat.log` | 29602 | `1b86635f05988b2c204e2de16c0cf49c8ea64249981ec1364f571f28aeb2142b` |  |
| 08 | funfun | 244 | 244 | 243 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg08_funfun_rerun.log` | 68149 | `f1ed3fbec61624da253031cf9341a0e1ec8b71799efeee99d44ec2fe86fca3be` | seg08：原份有效；因 20:24 掐断丢主报告，补产物重跑，两份 summary 逐字相同（SUMMARY_IDENTICAL=True） |
| 09 | general | 21 | 21 | 21 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg09_general.log` | 8627 | `90e3240e4d14ac355fd18e97c365953b483a59c4c4067300a7d360e0359c2fad` | seg09：首份 224 B 残日志作废，掐断重跑 |
| 10 | graphics | 42 | 42 | 42 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg10_graphics.log` | 13939 | `b85ba7216e71800a7735d0fd9bf415ed575711cc8d46939d3245697dce77dd35` |  |
| 11 | image | 196 | 189 | 122 | 0 | 29 | 40 | 0 | 5 | 0 | 2 | 24 | MATCH | `COMPARE_seg11_image.log` | 40925 | `a430998f67083ef41f834b58b310753db25a16236bcc8b7f5c39d394b2fa9a42` |  |
| 12 | images | 58 | 58 | 58 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg12_images.log` | 20043 | `015cc2a14ddb3de61168f281d2c7b4a871507448e516b0c6b848d1cc816737b7` |  |
| 13 | images_nongraphics | 7 | 7 | 7 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg13_images_nongraphics.log` | 5798 | `acec8a27b3a7b2ac1e0b74f308b0c43128b16f078f3c2529cbe5aef4833bcdc1` |  |
| 14 | indexing | 7 | 7 | 7 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg14_indexing.log` | 5755 | `a6ddea59712132eaeb63a91bbcf5a12313584da6e21cd05406fc0706fff261e7` |  |
| 15 | io | 91 | 91 | 91 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg15_io_rerun.log` | 33456 | `9a4b7be50dccf02b352a4ddadfbcc3fbd7f5ba351cff8ff39259d266afe20df5` | seg15：合批跑（违规形态，收到「一段一进程」令前）→ 单进程重跑，六元组 91/0/0/0/0/0 一致 |
| 16 | iofun | 35 | 35 | 35 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg16_iofun_rerun.log` | 13275 | `0525c7a4a99d8d9af1d8fd1415660bd01aef42bbe494790dfa2118ff6cedfc92` | seg16：同上，35/0/0/0/0/0 一致 |
| 17 | lang | 49 | 49 | 49 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg17_lang_rerun.log` | 16391 | `580dc3226c3fa3f8bde4cdd73d7d267a6f7989511b42953b759e9b6e9aa7cf69` | seg17：同上，49/0/0/0/0/0 一致 |
| 18 | matfun | 259 | 259 | 252 | 0 | 7 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg18_matfun.log` | 81850 | `77a1315d4644f919efd661d3caadf5b9f8576ae4270f753166f41131311d6209` |  |
| 19 | mathvalidator | 28 | 28 | 28 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg19_mathvalidator.log` | 9712 | `59850c825c6f0733b2b3fb2f8d135183c06245709c4c04969e030b821887d647` |  |
| 20 | matlab_im | 14 | 14 | 14 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg20_matlab_im.log` | 9370 | `72913b3d94ee656c03c3e2d700c0f1f18acd7c05e8e4f84c43254f00b1340364` |  |
| 21 | matlab_sci | 79 | 79 | 79 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg21_matlab_sci.log` | 29055 | `23a8498eaac591d8ca249fd7f1a81c36486f3ccb3c23393ca18dcf5c000a24c1` |  |
| 22 | numerics | 21 | 14 | 15 | 0 | 1 | 0 | 0 | 5 | 2 | 0 | 0 | MATCH | `COMPARE_seg22_numerics.log` | 12072 | `f18cade641de21b410e7c744e862ec81a5580e446579650787ae937e93767b87` |  |
| 23 | ops | 91 | 91 | 85 | 0 | 6 | 0 | 0 | 0 | 0 | 0 | 6 | MATCH | `COMPARE_seg23_ops.log` | 22228 | `c1e81eb6a4248167f9ad6d7eb66e51be4e817d752e12f840c9775dd131aa53ab` |  |
| 24 | optimization | 74 | 42 | 43 | 2 | 5 | 0 | 0 | 24 | 8 | 0 | 3 | MATCH | `COMPARE_seg24_optimization.log` | 26182 | `6b025ca02ffa36e719d59e471c6d05fa947b973eb9b14c2b85f24022c2999ce8` |  |
| 25 | oss | 63 | 63 | 63 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg25_oss.log` | 16885 | `65da5afb7f4c1c483b2c0d98245f2d314afd04c9441a8460cb5ceff349c44958` |  |
| 26 | polyfun | 147 | 147 | 147 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg26_polyfun.log` | 38269 | `70c64a5808c08a68819fded6ca65dd31f44049d4f6d12d0959b0386ad8873e1b` |  |
| 27 | signal | 137 | 116 | 91 | 0 | 31 | 0 | 0 | 15 | 2 | 4 | 27 | MATCH | `COMPARE_seg27_signal.log` | 27942 | `53a817f2141feaafc0247dfe0164211439fe8a3be97fdcba8a3bfd2c71931d2b` |  |
| 28 | sparfun | 252 | 252 | 252 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg28_sparfun.log` | 55822 | `b6066f62fabe4d22f7bac183c8be063eb592da907ac972274dc9028185eb0b5f` |  |
| 29 | specfun | 182 | 182 | 182 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg29_specfun.log` | 41802 | `c8b91e6c982831ca0244605b48f88ff477a86d484f59ea875b60449ca96eaad6` |  |
| 30 | stats | 119 | 98 | 77 | 4 | 23 | 0 | 0 | 15 | 4 | 2 | 18 | MATCH | `COMPARE_seg30_stats.log` | 24461 | `d1cd64d8446a698a2c5bdc62cc4aa6bad68e6543ac5a45c46ea6790c55481e1a` |  |
| 31 | strfun | 98 | 98 | 98 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | MATCH | `COMPARE_seg31_strfun.log` | 24018 | `b0018fc6c739b7fe60e7226c4c6fe2545bd0b529517f54b37dcf2cc9119b270d` |  |
| 32 | timefun | 77 | 77 | 74 | 0 | 3 | 0 | 0 | 0 | 0 | 0 | 1 | MATCH | `COMPARE_seg32_timefun.log` | 20062 | `6f9f9894027a3c697a93b6ddb14863976b3751e4031ff72d2eaf81bbd164e508` |  |
| **合计** | 32 段 | **3241** | **3097** | **2930** | **10** | **153** | **40** | **4** | **104** | **29** | **11** | **95** | **MISMATCH=0** | — | — | — | — |

## 3. 自检

- 恒等式逐段校验：**32/32 MATCH，MISMATCH=0**。
- 八桶求和 32 段合计 = 3241，与「总例」列合计一致。
- `failed` 合计 = **10**，逐条见 `FAILED-CASES-ALL.md`。
- `acc` 合计 = **95**，逐条见 `WARN-ACCEPTED-INVALID-01.tsv`。
- 每段跑前均有带时间戳只读快照（`report_pre_segNN_*.md`），跑后三件验证（主报告存在 / 非空 / summary 可解析）均成立。

## 4. 本表不证明的东西

- 不证明 TensorLab 与 MATLAB 行为一致：`PASS` 只表示该用例的判据（数值容差或「双方都报错」）成立。
- `SKIP` ≠ 通过：skipped 是「未校验」。
- `failed=10` 不是全部缺陷数：WARN 桶里的 `accepted_invalid` 与「双方都报错但不比对 identifier」两类都不进 failed。
- 段报告 sha256 只锚定「我引用的那份字节」，不锚定内容为真。

## 5. 关于「段报告副本」与「主报告」的读法（2026-12-09 21:34 实测更正）

- **实测结论：`toolbox-report_segNN_*.md` 只含本段用例，不是累计报告。** 证据：`seg01_audiovideo` 副本 54 行＝该段 54 例；`seg32_timefun` 副本 77 行＝该段 77 例；`seg03_control` 副本 224 行＝该段 224 例。三份互不包含彼此内容。
- **`docs\testing\toolbox-report.md` 是单次运行的覆盖写产物**：现版 77 行 / 20,062 B / `6F9F9894…` = **只有 seg32 一段**，**不是 32 段全量**。全量只存在于 `raw\` 的 32 份段副本与本表。
- 因此 `seg32` 副本与现版主报告**逐字节相同**是必然的（seg32 是最后一段，跑完即写，此后未再改写），**不是误填、也不指向聚合文件**。
- 表内 `段报告 sha256` 对应**该段跑完那一刻**；主报告此后被后续段覆盖，不影响已落盘的段副本。
- **读表纪律**：任何人需要「全量报告」时，**不得**引 `docs\testing\toolbox-report.md`，只能引本表 + `raw\toolbox-report_seg*.md` 32 份。