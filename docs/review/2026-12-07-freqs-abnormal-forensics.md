# `freqs-abnormal-6/7` 取证：判「用例设计缺陷」还是「mlErr 抽取漏」

- **来源要求**：Leader 2026-12-07 07:15 ② —— `freqs-abnormal-6` / `optimget-abnormal-7` 用 raw Buffer 复跑，判「用例设计缺陷」或「mlErr 抽取漏」。
- **本次补完的**：`freqs-abnormal-6/7` 两例（`optimget-abnormal-7` 已由 `2026-12-07-458fn-which-all.md` 的 optimget 实跑表证实：`optimget([],'MaxIter',7)` → **返回 7、不报错**，即「双不报错 ⇒ 假 PASS」）。
- **执行**：2026-12-07 11:27–11:31（UTC+8），platform-eng-lead。

---

## 1. 用例原文（`tests/toolbox_cases/signal.json`，`freqs`）

```
setup: b=[1 2]; a=[1 2 1]; w=logspace(-1,1,8);   compare: h   tol: 1e-10
abnormal:  "h=freqs(b,[1 0 0],w);"   ← abnormal-6
           "h=freqs(b,a,-1);"        ← abnormal-7
```

## 2. 逐例对照（两侧都用真实执行，raw Buffer / fatal 解码）

| 用例 | MATLAB R2026a | TensorLab | 判读 |
|---|---|---|---|
| **abnormal-6** `h=freqs(b,[1 0 0],w)` | **不报错**，返回 8 个复数：`[-200-10i, -53.6539-5.17947i, -14.3937-2.6827i, -3.8614-1.3895i, -1.03589-0.719686i, -0.277899-0.372759i, -0.0745519-0.19307i, -0.02-0.1i]` | **不报错**，同一组值（显示 `-200.0000-10.0000i … -0.0200-0.1000i`），rc=0 | **双方都不报错、数值一致** ⇒ 挂在 `abnormal` 是**用例设计缺陷** |
| **abnormal-7** `h=freqs(b,a,-1)` | **报错** `MATLAB:freqs:expectedPositive`：「N 应为 正值。」 | **报错**：`Error: number of points must be a positive scalar`，rc=1 | 双方都报错 ⇒ **有效 abnormal** |

**MATLAB 侧原文**（`probe_freqs_abn.m`，`spawnSync` + Buffer + `TextDecoder('utf-8',{fatal:true})`，15.7 s，stderr 0，`U+FFFD=0`）：

```
IDCASE abnormal-6
IDOK|abnormal-6|class=double|numel=8|v=[-200-10i -53.6539-5.17947i ... -0.02-0.1i]
IDCASE abnormal-7
IDERR|abnormal-7|MATLAB:freqs:expectedPositive|N 应为 正值。
```

**TensorLab 侧**（`target\debug\tensorlab.exe`，**SHA-256 `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12`，mtime `2026-12-07 03:29:09 UTC`**）：

```
=== abnormal-6 ===  rc=0
-200.0000-10.0000i  -53.6539-5.1795i  -14.3937-2.6827i  -3.8614-1.3895i  -1.0359-0.7197i  -0.2779-0.3728i  -0.0746-0.1931i  -0.0200-0.1000i
=== abnormal-7 ===  rc=1
Error: number of points must be a positive scalar
```

## 3. 结论

1. **`freqs-abnormal-6` = 用例设计缺陷**，**不是** mlErr 抽取漏。
   依据：`a=[1 0 0]` 在 `freqs` 里是**合法**分母（`freqs` 在 `s=jw` 上求 `B/A`，`w>0` 时不会碰到 `a` 的零点），MATLAB 与 TL **都正常返回且数值一致**。
   它挂在 `abnormal` 只是因为"分母写成 `[1 0 0]` 看着像异常"，不是 MATLAB 会拒绝的输入。
   ⇒ runner 对它的判定必然落进「abnormal 但双方都不报错」那一类，属**假 PASS/WARN**，不是实现缺陷。
2. **`freqs-abnormal-7` = 有效 abnormal**（`w=-1` 被 MATLAB 以 `expectedPositive` 拒绝，TL 同样拒绝），保留。
3. **处置建议（需用户批准，本轮不动）**：`abnormal-6` 移到 `normal` 或 `boundary`（它是一组合法输入的数值对拍，双方一致、可直接作为 PASS 用例），或在 `note` 里显式标注"该条为合法输入，故意留在 abnormal 仅作占位"。
   **这是改用例分类，属敏感操作；本报告只取证、不改文件。**

## 4. 与 `optimget-abnormal-7` 的同类性

两例同构：**用例把 MATLAB 会正常接受的输入挂在 `abnormal`，导致「双方都不报错」被 runner 记成异常桶里的假结果**。
区别：`optimget` 那条已按用户 2026-12-07 10:26 批准**移入 `boundary`**（`TL-CASES-APPROVED-EDITS` B 项，`optimget-boundary-6`）。
`freqs-abnormal-6` 目前**没有批准**，因此保持原位、仅登记。

## 5. 复现命令

```powershell
# MATLAB 侧（独立探针，不占 runner）
node .tmp\k2probe\refetch\run_refetch.mjs probe_freqs_abn `
  "F:\软件开发\TensorLab\.tmp\k2probe\refetch" `
  "F:\软件开发\TensorLab\.tmp\k2probe\refetch\probe_freqs_abn"

# TensorLab 侧（脚本已落盘）
target\debug\tensorlab.exe run .tmp\k2probe\refetch\tl_freqs_abn6.m
target\debug\tensorlab.exe run .tmp\k2probe\refetch\tl_freqs_abn7.m
```

> **exe 身份必须一起报**：本文 TensorLab 侧结果绑定 `E274FD2D…4C12`（`2026-12-07 03:29:09 UTC`）。换 exe 后要重跑，不要拿旧结果当新代码的证据。
