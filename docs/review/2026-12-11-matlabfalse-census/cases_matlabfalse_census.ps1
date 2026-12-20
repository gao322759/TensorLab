# cases_matlabfalse_census.ps1  (ASCII only; PS 5.1 on GBK console)
# Question from leader: how many of the 3,248 case-table entries are actually EXECUTED with a
# numeric assertion, vs merely counted (matlab:false -> SKIP / abnormal -> PASS-unchecked)?
# Every number below is DERIVED FROM FILES. Read-only.

$ErrorActionPreference = 'Stop'
# Paths derived from script location (script sits at <repo>\docs\review\2026-12-11-matlabfalse-census)
$repo    = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$caseDir = Join-Path $repo 'tests\toolbox_cases'
$outDir  = $PSScriptRoot
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

# GRAPHICS_RE copied verbatim from tests\toolbox_compare.mjs:398-399 (case-insensitive)
$graphics = '\b(plot|plot3|figure|bode|bodemag|nichols|nyquist|pzplot|pzmap|margin|allmargin|semilogx|semilogy|loglog|histogram|bar|barh|stairs|stem|area|errorbar|imshow|imagesc|surf|mesh|contour|contourf|spectrogram|pspectrum|subplot|anova1|anova2|kruskalwallis|boxplot|qqplot|cdfplot)\s*\('

$lines = New-Object System.Collections.ArrayList
function Out($s) { [void]$lines.Add($s); Write-Output $s }

$files = Get-ChildItem $caseDir -Filter *.json -File | Sort-Object Name
$TOT_FILES = $files.Count

$totFuncs = 0; $totCases = 0
$totFalseFuncs = 0; $totFalseCases = 0
$totExplicitFalseCases = 0; $totGraphicsForcedCases = 0
$totExecCompare = 0; $totExecEmptyCompare = 0
$totAbnormalUnchecked = 0; $totSkipBound = 0
$perFile = @()

foreach ($f in $files) {
    $txt = [IO.File]::ReadAllText($f.FullName)
    $j = $txt | ConvertFrom-Json
    $fc = 0; $cases = 0; $falseFuncs = 0; $explicitFalse = 0; $gfxForced = 0
    $execCmp = 0; $execEmpty = 0; $abnUnchk = 0; $skipb = 0
    foreach ($fn in $j.functions) {
        $fc++
        $hasProp = ($null -ne $fn.PSObject.Properties['matlab'])
        $isFalse = $hasProp -and ($fn.matlab -eq $false)
        if ($isFalse) { $falseFuncs++ }
        $cmpN = 0
        if ($null -ne $fn.PSObject.Properties['compare']) { $cmpN = $fn.compare.Count }
        $setup = ''
        if ($null -ne $fn.PSObject.Properties['setup']) { $setup = [string]$fn.setup }
        foreach ($kind in @('normal','boundary','abnormal')) {
            $arr = $null
            if ($null -ne $fn.PSObject.Properties[$kind]) { $arr = $fn.$kind }
            if ($null -eq $arr) { continue }
            foreach ($code in $arr) {
                $cases++
                $c = [string]$code
                $gfx = ($setup -imatch $graphics) -or ($c -imatch $graphics)
                if ($isFalse) {
                    $explicitFalse++
                    if ($kind -eq 'abnormal') { $abnUnchk++ } else { $skipb++ }
                } elseif ($gfx) {
                    $gfxForced++
                    if ($kind -eq 'abnormal') { $abnUnchk++ } else { $skipb++ }
                } else {
                    if ($cmpN -gt 0) { $execCmp++ } else { $execEmpty++ }
                }
            }
        }
    }
    $perFile += [pscustomobject]@{
        File = $f.Name; Funcs = $fc; Cases = $cases; FalseFuncs = $falseFuncs
        ExplicitFalseCases = $explicitFalse; GraphicsForcedCases = $gfxForced
        ExecWithCompare = $execCmp; ExecEmptyCompare = $execEmpty
        AbnormalUnchecked = $abnUnchk; SkipBound = $skipb
    }
    $totFuncs += $fc; $totCases += $cases; $totFalseFuncs += $falseFuncs
    $totFalseCases += $explicitFalse
    $totExplicitFalseCases += $explicitFalse; $totGraphicsForcedCases += $gfxForced
    $totExecCompare += $execCmp; $totExecEmptyCompare += $execEmpty
    $totAbnormalUnchecked += $abnUnchk; $totSkipBound += $skipb
}

Out '=== A. per-file census (derived; matlab absent => true, per toolbox_compare.mjs:218) ==='
Out ('{0,-28} {1,6} {2,6} {3,6} {4,7} {5,8} {6,6} {7,6} {8,7} {9,6}' -f 'file','funcs','cases','mFalsF','mFCase','gfxForce','execC','execE','abnUnch','skpBnd')
foreach ($r in $perFile) {
    Out ('{0,-28} {1,6} {2,6} {3,6} {4,7} {5,8} {6,6} {7,6} {8,7} {9,6}' -f $r.File,$r.Funcs,$r.Cases,$r.FalseFuncs,$r.ExplicitFalseCases,$r.GraphicsForcedCases,$r.ExecWithCompare,$r.ExecEmptyCompare,$r.AbnormalUnchecked,$r.SkipBound)
}

Out ''
Out '=== B. totals (every number derived) ==='
Out ('FILES                     = {0}' -f $TOT_FILES)
Out ('FUNCS                     = {0}' -f $totFuncs)
Out ('CASES (normal+boundary+abnormal) = {0}' -f $totCases)
Out ('  1. EXEC + compare[] non-empty (真数值断言)   = {0}' -f $totExecCompare)
Out ('  2. EXEC + compare[] EMPTY  (执行但不比对 => PASS 无差值) = {0}' -f $totExecEmptyCompare)
Out ('  3. SKIP-bound: matlab:false and kind in (normal,boundary) = {0}' -f $totSkipBound)
Out ('     of which explicit matlab:false functions        = {0}' -f ($totExplicitFalseCases - $totAbnormalUnchecked))
Out ('     of which graphics-forced (matlab:true but GRAPHICS_RE) = {0}' -f $totGraphicsForcedCases)
Out ('  4. abnormal + no-MATLAB (verdict=PASS-unchecked 或 WARN) = {0}' -f $totAbnormalUnchecked)
Out ('  functions with explicit matlab:false = {0}' -f $totFalseFuncs)
Out ('  cases inside explicit matlab:false functions = {0}' -f $totExplicitFalseCases)

Out ''
Out '=== C. R17 assertions (EXPECT from a second, independent count) ==='
$sumBuckets = $totExecCompare + $totExecEmptyCompare + $totSkipBound + $totAbnormalUnchecked
$EXPECT_CASES = 3248
Out ('EXPECT_CASES(独立记数)={0}  ACTUAL_CASES(逐文件求和)={1}  EQUAL={2}' -f $EXPECT_CASES, $totCases, ($EXPECT_CASES -eq $totCases))
Out ('buckets sum={0}  EQUAL_CASES={1}' -f $sumBuckets, ($sumBuckets -eq $totCases))
Out ('denominator > 0 : {0}' -f ($totCases -gt 0))
Out ('EXEC_WITH_COMPARE_SHARE = {0} / {1} = {2}%' -f $totExecCompare, $totCases, [math]::Round(100.0*$totExecCompare/$totCases,2))

# ---------------- D. imnoise: what changed PRE vs POST ----------------
Out ''
Out '=== D. image.json imnoise: PRE -> POST diff (derived from ruler-backup copies) ==='
$preF = Join-Path $repo 'docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\image.json.PRE'
$postF = Join-Path $repo 'tests\toolbox_cases\image.json'
$pre = ([IO.File]::ReadAllText($preF) | ConvertFrom-Json)
$post = ([IO.File]::ReadAllText($postF) | ConvertFrom-Json)
$preFn = $pre.functions | Where-Object { $_.name -eq 'imnoise' }
$postFn = $post.functions | Where-Object { $_.name -eq 'imnoise' }
Out ('  PRE : matlab={0}  compare.Count={1}  normal/boundary/abnormal = {2}/{3}/{4}' -f $preFn.matlab, $preFn.compare.Count, $preFn.normal.Count, $preFn.boundary.Count, $preFn.abnormal.Count)
Out ('  POST: matlab={0}  compare.Count={1}  normal/boundary/abnormal = {2}/{3}/{4}' -f $postFn.matlab, $postFn.compare.Count, $postFn.normal.Count, $postFn.boundary.Count, $postFn.abnormal.Count)
foreach ($kind in @('normal','boundary','abnormal')) {
    $before = @(); foreach ($x in $preFn.$kind) { $before += [string]$x }
    $added = @()
    foreach ($x in $postFn.$kind) { if ($before -notcontains [string]$x) { $added += [string]$x } }
    $removed = @()
    foreach ($x in $before) { $after = @(); foreach ($y in $postFn.$kind) { $after += [string]$y }; if ($after -notcontains $x) { $removed += $x } }
    Out ('  kind={0}  ADDED={1}  REMOVED={2}' -f $kind, $added.Count, $removed.Count)
    foreach ($a in $added) { Out ('    + ' + $a) }
    foreach ($r in $removed) { Out ('    - ' + $r) }
}
Out ''
Out ('  imnoise note (POST, verbatim): ' + [string]$postFn.note)

$lines -join "`r`n" | Set-Content -Path (Join-Path $outDir 'census.out.txt') -Encoding UTF8
