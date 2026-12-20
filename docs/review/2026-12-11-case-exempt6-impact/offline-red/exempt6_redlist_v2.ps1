# exempt6_redlist_v2.ps1  (ASCII only; PS 5.1 on GBK console)
# Question (leader): if the 6-name case exemption were withdrawn, which entries turn RED?
# Scope: the ONLY implementation point of that exemption is registry.rs lookup (eq_ignore_ascii_case).
# Method: all numbers derived from source files (R17-2). Read-only, no cargo, no compile.

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
$root = Join-Path $repo 'third_party\runmat\runmat-builtins\src'
$defDir = Join-Path $root 'catalog\definitions'
$regFile = Join-Path $root 'catalog\registry.rs'
$tstFile = Join-Path $root 'catalog\tests.rs'
$outDir = $PSScriptRoot

function Sev($p) {
    $b = [IO.File]::ReadAllBytes($p)
    $sha = [Security.Cryptography.SHA256]::Create()
    $h = ($sha.ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join ''
    $lf = 0; $cr = 0; $bare = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($b[$i] -eq 0x0A) { $lf++; if (($i -eq 0) -or ($b[$i-1] -ne 0x0D)) { $bare++ } }
        elseif ($b[$i] -eq 0x0D) { $cr++ }
    }
    return [pscustomobject]@{ BYTES = $b.Length; SHA = $h; SHORT = $h.Substring(0,8) + '...' + $h.Substring(56); LF = $lf; CR = $cr; BARE = $bare; LONE = $cr - ($lf - $bare) }
}

$lines = New-Object System.Collections.ArrayList
function Out($s) { [void]$lines.Add($s); Write-Output $s }

Out '=== 0. in-tree read-only files (7-tuple, derived) ==='
foreach ($f in @($regFile, $tstFile)) {
    $s = Sev $f
    Out ('{0,-14} BYTES={1,7} SHA={2} ({3}) LF={4} CR={5} BARE_LF={6} LONE_CR={7}' -f (Split-Path $f -Leaf), $s.BYTES, $s.SHA, $s.SHORT, $s.LF, $s.CR, $s.BARE, $s.LONE)
}

# ---- 1. entry names derived from catalog\definitions\*.rs ----
$entryRx = [regex]'(?m)^\s*identity: BuiltinCatalogIdentity \{ name: "([^"]+)" \}'
$entryNames = New-Object System.Collections.ArrayList
$entrySrc = @{}
foreach ($df in (Get-ChildItem $defDir -Filter *.rs -File)) {
    $txt = [IO.File]::ReadAllText($df.FullName)
    foreach ($m in $entryRx.Matches($txt)) {
        $n = $m.Groups[1].Value
        if (-not $entryNames.Contains($n)) { [void]$entryNames.Add($n); $entrySrc[$n] = $df.Name }
    }
}
Out ''
Out '=== 1. catalog entry identity.name (derived from catalog\definitions\*.rs) ==='
foreach ($n in ($entryNames | Sort-Object)) { Out ('  identity.name = "{0}"   <- {1}' -f $n, $entrySrc[$n]) }
$EXPECT_ENTRIES = 6
$ACTUAL_ENTRIES = $entryNames.Count
Out ('  EXPECT_ENTRIES={0}  ACTUAL_ENTRIES={1}  EQUAL={2}' -f $EXPECT_ENTRIES, $ACTUAL_ENTRIES, ($EXPECT_ENTRIES -eq $ACTUAL_ENTRIES))
if ($ACTUAL_ENTRIES -le 0) { Out '  ABORT: denominator is zero (bad-rule form 3: empty set)'; exit 2 }
if ($EXPECT_ENTRIES -ne $ACTUAL_ENTRIES) { Out '  ABORT: entry count mismatch'; exit 2 }
$allLower = $true
foreach ($n in $entryNames) { if ($n -cne $n.ToLowerInvariant()) { $allLower = $false } }
Out ('  ALL_ENTRY_NAMES_LOWERCASE={0}' -f $allLower)

# ---- 2. where the case bridge lives ----
$regTxt = [IO.File]::ReadAllText($regFile)
$bridgeN = ([regex]'eq_ignore_ascii_case').Matches($regTxt).Count
$i = 0; $regLine = 0
foreach ($ln in ($regTxt -split "`r?`n")) { $i++; if ($ln -match 'eq_ignore_ascii_case') { $regLine = $i } }
Out ''
Out '=== 2. sole case bridge ==='
Out ('  registry.rs:{0}  eq_ignore_ascii_case occurrences={1}' -f $regLine, $bridgeN)

# ---- 3. call sites ----
$tstTxt = [IO.File]::ReadAllText($tstFile)
$callRx = [regex]'builtin_catalog_entry_by_name\("([^"]+)"\)'
$bareRx = [regex]'builtin_catalog_entry_by_name\('
$ACTUAL_CALLS = $callRx.Matches($tstTxt).Count
$EXPECT_CALLS = $bareRx.Matches($tstTxt).Count
Out ''
Out '=== 3. call sites in catalog\tests.rs ==='
Out ('  EXPECT_CALLS(bare)={0}  ACTUAL_CALLS(with literal arg)={1}  EQUAL={2}' -f $EXPECT_CALLS, $ACTUAL_CALLS, ($EXPECT_CALLS -eq $ACTUAL_CALLS))
if ($ACTUAL_CALLS -le 0) { Out '  ABORT: call-site denominator is zero'; exit 2 }
if ($EXPECT_CALLS -ne $ACTUAL_CALLS) { Out '  ABORT: unequal counts, stop'; exit 2 }

$fnRx = [regex]'(?m)^fn ([A-Za-z0-9_]+)\('
$fnPos = @()
foreach ($m in $fnRx.Matches($tstTxt)) { $fnPos += [pscustomobject]@{ Pos = $m.Index; Name = $m.Groups[1].Value } }

$redExact = 0; $redIcase = 0
$redTests = @()
foreach ($m in $callRx.Matches($tstTxt)) {
    $lit = $m.Groups[1].Value
    $lineNo = (($tstTxt.Substring(0, $m.Index)) -split "`n").Count
    $fn = '(none)'
    foreach ($f in $fnPos) { if ($f.Pos -lt $m.Index) { $fn = $f.Name } }
    $hitExact = ($entryNames -ccontains $lit)
    $hitIcase = $false
    foreach ($e in $entryNames) { if ([string]::Equals($e, $lit, [StringComparison]::OrdinalIgnoreCase)) { $hitIcase = $true } }
    if (-not $hitExact) {
        $redExact++
        if (-not $redTests.Contains($fn)) { $redTests += $fn }
    }
    if (-not $hitIcase) { $redIcase++ }
    Out ('  :{0,-5} literal="{1,-8}" hit_exact={2,-5} hit_icase={3,-5} test_fn={4}' -f $lineNo, $lit, $hitExact, $hitIcase, $fn)
}

Out ''
Out '=== 4. reduction (derived) ==='
Out ('  call sites total            = {0}' -f $ACTUAL_CALLS)
Out ('  MISS under EXACT            = {0}' -f $redExact)
Out ('  MISS under IGNORE_CASE      = {0}' -f $redIcase)
Out ('  RED #[test] entries         = {0}' -f $redTests.Count)
foreach ($t in $redTests) { Out ('    RED test = {0}' -f $t) }
Out ''
Out '=== 5. what this does NOT prove ==='
Out '  - Not compiled, cargo test NOT run. Derived by static reduction over the exact-match predicate.'
Out '  - Assumes withdrawal is implemented only at registry.rs eq_ignore_ascii_case -> == (derived in section 2).'
Out '  - Does NOT cover dispatcher / is_builtin / builtin_name_is_known case behaviour for .m scripts (L2 layer, separate batch).'
Out '  - Does NOT cover other crates: their uppercase literals of these 6 names were enumerated repo-wide and are display labels (Value::Struct => "Struct", zplane label "Zeros"), not lookups.'

$lines -join "`r`n" | Set-Content -Path (Join-Path $outDir 'redlist.out.txt') -Encoding UTF8
