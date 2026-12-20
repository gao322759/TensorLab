
### R22 追加（**正例写死成可执行形态：`Same()` 布尔 + 两长度 + `FIRST_DIFF`，三输出缺一不算通过**；2026-12-11T05:41 team-leader 补令，platform-eng 落）

- **原句（team-leader 2026-12-11 05:41:01 逐字）**：「请把正例写死成可执行形态：`Same(bytesA,bytesB)` 返回布尔 + `bytesA.Length/bytesB.Length` 两个数 + （纯追加时）`FIRST_DIFF` 一个数。**三个输出缺一不算通过**——只给 `EQUALS_PRE=True` 仍是单点，因为它无法区分『真的相等』与『比较函数本身写坏了』。」
- **为什么单点不够**：`EQUALS_PRE=True` 这一条**自身可以被写坏的数字伪造**——本批我自己的 `append_meta_r20_r21.ps1` 就用一个减号把「比较」变成了「长度相减」，输出 `EQUALS_PRE=0`（空断言）；若它当时恰好输出 `True`，只看这一条的人**没有任何手段**发现比较根本没发生。加两个长度 + `FIRST_DIFF` 之后，这三种失败形态可分辨：**比较没跑**（两长度正常但布尔与 sha 不一致）、**比较跑错对象**（长度差不为宣布值）、**真的不等**（`FIRST_DIFF ≥ 0`）。
- **可执行正例（照抄即可，PS 5.1 兼容）**：
  ```powershell
  function Same([byte[]]$a, [byte[]]$b) {
    if ($a.Length -ne $b.Length) { return $false }
    for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { return $false } }
    return $true
  }
  function FirstDiff([byte[]]$a, [byte[]]$b) {
    $n = [Math]::Min($a.Length, $b.Length)
    for ($i = 0; $i -lt $n; $i++) { if ($a[$i] -ne $b[$i]) { return $i } }
    if ($a.Length -ne $b.Length) { return $n }
    return -1
  }
  $pre  = [IO.File]::ReadAllBytes($targetBefore)
  $post = [IO.File]::ReadAllBytes($targetAfter)
  $head = New-Object byte[] $pre.Length
  [Array]::Copy($post, 0, $head, 0, $pre.Length)      # 纯追加时取前段
  "A_LEN={0} B_LEN={1}" -f $head.Length, $pre.Length
  "SAME={0}"        -f (Same $head $pre)               # 输出 1：布尔
  "FIRST_DIFF={0}"  -f (FirstDiff $head $pre)          # 输出 3：-1 才算逐字节相等
  "A_SHA={0}" -f (([Security.Cryptography.SHA256]::Create().ComputeHash($head) | ForEach-Object { $_.ToString('X2') }) -join '')
  ```
- **验收式（三输出 + 一独立口径）**：`A_LEN` 与 `B_LEN` 两数打印且与宣布的字节差一致；`SAME=True`；`FIRST_DIFF=-1`；再加**一条独立口径**（前段 sha 与快照 sha 相同，或反向重建字节 == 原文件），四条齐了才算「可逆 / 等价」成立。
- **禁止的简写**：只写 `EQUALS_PRE=True`、只写 `DELTA_BYTES=<期望值>`、只写「长度相等」、只写 sha 相等而无长度与 `FIRST_DIFF`。凡此四种，一律视为**未验证**。
