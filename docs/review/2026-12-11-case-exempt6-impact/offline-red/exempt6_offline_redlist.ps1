# exempt6_offline_redlist.ps1  (ASCII only on purpose: PS 5.1 + GBK console)
# Purpose: derive, mechanically, WHICH entries of `cargo test -p runmat-builtins`
# would turn RED if the 6-name case exemption were withdrawn (registry exact match).
# Method: every number printed here is DERIVED FROM SOURCE FILES (R17-2), never hand-written.
# No compilation, no cargo, nothing written outside this folder. In-tree bytes are only READ.

$ErrorActionPreference = 'Stop'
$root = 'F:\软件开发\TensorLab\third_party\runmat\runmat-builtins\src'
$defDir = Join-Path $root 'catalog\definitions'
$regFile = Join-Path $root 'catalog\registry.rs'
$tstFile = Join-Path $root 'catalog\tests.rs'
$outDir = 'F:\软件开发\TensorLab\docs\review\2026-12-11-case-exempt6-impact\offline-red'

function Sev($p) {
    $b = [IO.File]::ReadAllBytes($p)
    $sha = [Security.Cryptography.SHA256]::Create()
    $h = ($sha.ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join ''
    $lf = 0; $cr = 0; $bare = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($b[$i] -eq 0x0A) { $lf++; if (($i -eq 0) -or ($b[$i-1] -ne 0x0D)) { $bare++ } }
        elseif ($b[$i] -eq 0x0D) { $cr++ }
    }
    return [pscustomobject]@{ BYTES = $b.Length; SHA = $h; SHA8 = $h.Substring(0,8) + '...' + $h.Substring(56); LF = $lf; CR = $cr; BARE = $bare; LONE = $cr - ($lf - $bare) }
}

$lines = New-Object System.Collections.ArrayList
function Out($s) { [void]$lines.Add($s); Write-Output $s }

Out '=== 0. in-tree 只读件七元（脚本派生）==='
foreach ($f in @($regFile, $tstFile)) {
    $s = Sev $f
    Out ('{0,-22} BYTES={1,7} SHA={2}  ({3})' -f (Split-Path $f -Leaf), $s.BYTES, $s.SHA, $s.SHA8)
}

# ---------- 1. entry names: derived from definitions\*.rs ----------
$entryRx = [regex]'(?m)^\s*identity: BuiltinCatalogIdentity \{ name: "([^"]+)" \}'
$entryNames = New-Object System.Collections.ArrayList
$entrySrc = @{}
foreach ($df in (Get-ChildItem $defDir -Filter *.rs -File)) {
    $txt = [IO.File]::ReadAllText($df.FullName)
    foreach ($m in $entryRx.Matches($txt)) {
        $n = $m.Groups[1].Value
        if (-not $entryNames.Contains($n)) {
            [void]$entryNames.Add($n)
            $entrySrc[$n] = (Split-Path $df.FullName -Leaf)
        }
    }
}
Out ''
Out '=== 1. 6 个 catalog entry 的 identity.name（从 catalog\definitions\*.rs 派生）==='
foreach ($n in ($entryNames | Sort-Object)) {
    Out ('  entry identity.name = "{0}"   <- {1}' -f $n, $entrySrc[$n])
}
$EXPECT_ENTRIES = 6
$ACTUAL_ENTRIES = $entryNames.Count
Out ('  EXPECT_ENTRIES={0}  ACTUAL_ENTRIES={1}  EQUAL={2}' -f $EXPECT_ENTRIES, $ACTUAL_ENTRIES, ($EXPECT_ENTRIES -eq $ACTUAL_ENTRIES))
if ($ACTUAL_ENTRIES -le 0) { Out '  ABORT: denominator is zero (rule bad form: empty set)'; exit 2 }
if ($EXPECT_ENTRIES -ne $ACTUAL_ENTRIES) { Out '  ABORT: entry count mismatch'; exit 2 }
$allLower = $true
foreach ($n in $entryNames) { if ($n -cne $n.ToLowerInvariant()) { $allLower = $false } }
Out ('  ALL_ENTRY_NAMES_ARE_LOWERCASE={0}' -f $allLower)

# ---------- 2. where the case bridge lives ----------
$regTxt = [IO.File]::ReadAllText($regFile)
$bridgeRx = [regex]'eq_ignore_ascii_case'
$bridgeN = $bridgeRx.Matches($regTxt).Count
$regLine = 0
$i = 0
foreach ($ln in ($regTxt -split "`r?`n")) { $i++; if ($ln -match 'eq_ignore_ascii_case') { $regLine = $i } }
Out ''
Out '=== 2. 大小写豁免的唯一点（registry.rs）==='
Out ('  registry.rs:{0}  eq_ignore_ascii_case 命中数={1}' -f $regLine, $bridgeN)

# ---------- 3. call sites of builtin_catalog_entry_by_name in tests.rs ----------
$tstTxt = [IO.File]::ReadAllText($tstFile)
$callRx = [regex]'builtin_catalog_entry_by_name\("([^"]+)"\)'
$bareRx = [regex]'builtin_catalog_entry_by_name\('
$ACTUAL_CALLS = $callRx.Matches($tstTxt).Count
$EXPECT_CALLS = $bareRx.Matches($tstTxt).Count
Out ''
Out '=== 3. catalog\tests.rs 中 builtin_catalog_entry_by_name("...") 调用点 ==='
Out ('  EXPECT_CALLS={0} (裸调用计数)  ACTUAL_CALLS={1} (带字面量参数计数)  EQUAL={2}' -f $EXPECT_CALLS, $ACTUAL_CALLS, ($EXPECT_CALLS -eq $ACTUAL_CALLS))
if ($ACTUAL_CALLS -le 0) { Out '  ABORT: call-site denominator is zero'; exit 2 }
if ($EXPECT_CALLS -ne $ACTUAL_CALLS) { Out '  ABORT: must not proceed on unequal counts'; exit 2 }

# line numbers + enclosing #[test] fn name
$testFnRx = [regex]'(?m)^fn ([A-Za-z0-9_]+)\('
$fnPos = @()
foreach ($m in $testFnRx.Matches($tstTxt)) { $fnPos += [pscustomobject]@{ Pos = $m.Index; Name = $m.Groups[1].Value } }

$rowsOut = @()
$redExact = 0
$redIcase = 0
foreach ($m in $callRx.Matches($tstTxt)) {
    $lit = $m.Groups[1].Value
    $before = $tstTxt.Substring(0, $m.Index)
    $lineNo = ($before -split "`n").Count
    $fn = '(none)'
    foreach ($f in $fnPos) { if ($f.Pos -lt $m.Index) { $fn = $f.Name } }
    # exact match (withdrawal): entry name must equal literal, byte for byte, case sensitive
    $hitExact = ($entryNames -ccontains $lit)
    # ignore-case match (current behaviour)
    $hitIcase = $false
    foreach ($e in $entryNames) { if ([string]::Equals($e, $lit, [StringComparison]::OrdinalIgnoreCase)) { $hitIcase = $true } }
    if (-not $hitExact) { $redExact++ }
    if (-not $hitIcase) { $redIcase++ }
    $rowsOut += ('  :{0,-5} literal="{1,-8}" exact={2,-5} icase={3,-5} fn={4}' -f $lineNo, $lit, $hitExact, $hitIcase, $fn)
}
foreach ($r in $rowsOut) { Out $r }

Out ''
Out '=== 4. 归约结论（脚本派生，非人手填写）==='
Out ('  调用点总数              = {0}' -f $ACTUAL_CALLS)
Out ('  EXACT 下会 miss 的调用点 = {0}' -f $redExact)
Out ('  ICASE 下会 miss 的调用点 = {0}' -f $redIcase)
$redTests = @()
foreach ($m in $callRx.Matches($tstTxt)) {
    $lit = $m.Groups[1].Value
    if ($entryNames -ccontains $lit) { continue }
    $before = $tstTxt.Substring(0, $m.Index)
    $fn = '(none)'
    foreach ($f in $fnPos) { if ($f.Pos -lt $m.Index) { $fn = $f.Name } }
    if (-not $redTests.Contains($fn)) { $redTests += $fn }
}
Out ('  EXACT 下会 RED 的 #[test] 条目数 = {0}' -f $redTests.Count)
foreach ($t in $redTests) { Out ('    RED test fn = {0}' -f $t) }
Out ''
Out '=== 5. 未覆盖声明（不得当已证）==='
Out '  - 本清单由「精确匹配谓词 + 全量调用点枚举」静态归约得出；本 crate 未编译、cargo test 未运行。'
Out '  - 归约的前提：撤豁免的唯一实现点是 registry.rs 的 eq_ignore_ascii_case -> ==（已由上表第 2 节派生）。'
Out '  - 不覆盖：dispatcher / is_builtin / builtin_name_is_known 侧的 .m 脚本调用大小写行为（属 L2 语言层，另一批）。'

$lines -join "`r`n" | Set-Content -Path (Join-Path $outDir 'redlist.out.txt') -Encoding UTF8
