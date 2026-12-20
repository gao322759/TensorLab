# ASCII-only. G6 acceptance verification: derives every count, machine-checks BOTH value columns
# against the measured .out files, and prints one-line identities. Writes nothing; exit 1 on any failure.
#
# Assertion accounting (all runtime-counted, nothing hand-written):
#   per VALUE row : 5  -> TL_PROV / ML_PROV / eq / chg / NC
#   per T     row : 2  -> PROV(TL+ML) / eq
#   global        : every Check() call
#
# Naming (no ambiguity): EQ_ML = "AFTER equals ML"; UNCHANGED = "BEFORE equals AFTER"; NC = "not equal to ML".
# Identities: EQ_ML + NC = ROWS ; CHANGED is a SUBSET of EQ_ML ; EQ_ML == CHANGED_AND_EQ_ML + UNCHANGED_AND_EQ_ML.
# Anti-vacuous: empty label set / both sides pointing at the same file would make every comparison
# trivially true, so label counts must be > 0 and the four .out files must have 4 distinct sha256.
# Line endings: this .ps1 is LF; the log written by the caller's `*>` redirect is CRLF (PowerShell
# redirection) -- different bytes, same content, do not read that as a content difference.
# Self-test: -SkipSegment lets a negative-test harness run on copies outside the repo.
param([switch]$SkipSegment)
$ErrorActionPreference = 'Stop'
$unit = $PSScriptRoot
$repo = Split-Path (Split-Path (Split-Path $unit -Parent) -Parent) -Parent

$tlProbe = Join-Path $unit 'tl_exact0.m'
$foldProbe = Join-Path $unit 'fold_probe.m'
$tableFile = Join-Path $unit 'G6-ACCEPTANCE-TABLE.md'
$tlOut = Join-Path $unit 'tl_exact0.out.txt'
$mlOut = Join-Path $unit 'ml_exact0.out.txt'
$tlFoldOut = Join-Path $unit 'fold_probe.out.txt'
$mlFoldOut = Join-Path $unit 'ml_fold_probe.out.txt'
$timesRs = Join-Path $repo 'third_party\runmat\runmat-runtime\src\builtins\math\elementwise\times.rs'
$segPre = Join-Path $unit 'times_713_727_pre.txt'

$script:RowAsserts = 0
$script:GlobalChecks = 0
$fail = New-Object System.Collections.Generic.List[string]

function Check([string]$name, [object]$expect, [object]$actual) {
    $script:GlobalChecks++
    $ok = ($expect -eq $actual)
    Write-Output ("{0}|EXPECT={1}|ACTUAL={2}|ASSERT={3}" -f $name, $expect, $actual, $ok)
    if (-not $ok) { $fail.Add($name) }
}
function RowCheck([string]$name, [object]$expect, [object]$actual) {
    $script:RowAsserts++
    $ok = ($expect -eq $actual)
    if (-not $ok) {
        Write-Output ("ROWFAIL|{0}|EXPECT={1}|ACTUAL={2}" -f $name, $expect, $actual)
        $fail.Add($name)
    }
}
function Norm([string]$s) {
    if ($null -eq $s) { return '' }
    return ($s.Trim().Replace('`', '').Replace(' ', ''))
}

# ---------- 1. cell counts derived from the .m sources (unique labels; ERR lines share the label) ----------
$tlText = [System.IO.File]::ReadAllText($tlProbe)
$foldText = [System.IO.File]::ReadAllText($foldProbe)
function UniqueLabels([string]$text, [string]$class) {
    $m = [regex]::Matches($text, "fprintf\('([PNRFT]\d+) ")
    $set = New-Object System.Collections.Generic.HashSet[string]
    foreach ($x in $m) {
        $lab = $x.Groups[1].Value
        if ($lab -match ('^' + $class)) { [void]$set.Add($lab) }
    }
    return $set.Count
}
$expTL = UniqueLabels $tlText 'P|N|R'
$expF = UniqueLabels $foldText 'F'
$expT = UniqueLabels $foldText 'T'
Write-Output ("DERIVED_FROM_SOURCES|TL_PROBE_CELLS={0}|FOLD_F_CELLS={1}|FOLD_T_CELLS={2}" -f $expTL, $expF, $expT)

# ---------- 2. parse the four measured .out files: label -> {line, value} ----------
function ParseOut([string]$path) {
    $map = @{}
    $lines = [System.IO.File]::ReadAllLines($path)
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $ln = $lines[$i]
        if ($ln -match '^([PNRFT]\d+) re=(\S+) im=(\S+)$') {
            $map[$Matches[1]] = [pscustomobject]@{ Line = ($i + 1); Value = ('(' + $Matches[2] + ',' + $Matches[3] + ')') }
        }
        elseif ($ln -match '^(R\d+) ctrl real Inf\*0 re=(\S+)$') {
            $map[$Matches[1]] = [pscustomobject]@{ Line = ($i + 1); Value = $Matches[2] }
        }
        elseif ($ln -match '^(T\d+) .*=(\S+)$') {
            $map[$Matches[1]] = [pscustomobject]@{ Line = ($i + 1); Value = $Matches[2] }
        }
    }
    return $map
}
$tlX = ParseOut $tlOut
$mlX = ParseOut $mlOut
$tlFold = ParseOut $tlFoldOut
$mlFold = ParseOut $mlFoldOut
Write-Output ("OUTFILES_PARSED|TL_EXACT={0}|ML_EXACT={1}|TL_FOLD={2}|ML_FOLD={3}" -f $tlX.Count, $mlX.Count, $tlFold.Count, $mlFold.Count)

# ---------- 2b. ANTI-VACUOUS guards (empty label set / same object on both sides would make every
# comparison trivially true; that failure mode is exactly "denominator 0 or both sides the same") ----------
Check 'NONVACUOUS_SOURCE_LABELS' $true (($expTL -gt 0) -and ($expF -gt 0) -and ($expT -gt 0))
Check 'OUTFILE_TL_EXACT_LABELS' $expTL $tlX.Count
Check 'OUTFILE_ML_EXACT_LABELS' $expTL $mlX.Count
Check 'OUTFILE_TL_FOLD_LABELS' ($expF + $expT) $tlFold.Count
Check 'OUTFILE_ML_FOLD_LABELS' ($expF + $expT) $mlFold.Count
$shas = @(
    (Get-FileHash $tlOut -Algorithm SHA256).Hash,
    (Get-FileHash $mlOut -Algorithm SHA256).Hash,
    (Get-FileHash $tlFoldOut -Algorithm SHA256).Hash,
    (Get-FileHash $mlFoldOut -Algorithm SHA256).Hash
)
$distinct = ($shas | Sort-Object -Unique).Count
Write-Output ("OUTFILES_SHA_DISTINCT|DISTINCT={0}|OF={1}" -f $distinct, $shas.Count)
Check 'OUTFILES_NOT_SAME_OBJECT' 4 $distinct

# ---------- 3. parse the merged table ----------
$rows = Get-Content $tableFile -Encoding UTF8
$cells = @()
$types = @()
foreach ($line in $rows) {
    if ($line -match '^\|\s*(P|N|R)\d+\s*\|' -or $line -match '^\|\s*F\d+\s*\|') {
        $f = $line.Split('|')
        $cells += [pscustomobject]@{
            Id = (Norm $f[1]); Before = (Norm $f[4]); After = (Norm $f[5]); Ml = (Norm $f[6])
            EqCol = (Norm $f[7]); ChgCol = (Norm $f[8]); NcCol = (Norm $f[9]); Ln = [int](Norm $f[10])
        }
    }
    elseif ($line -match '^\|\s*T\d+\s*\|') {
        $f = $line.Split('|')
        $types += [pscustomobject]@{
            Id = (Norm $f[1]); Tl = (Norm $f[3]); Ml = (Norm $f[4]); EqCol = (Norm $f[5]); Ln = [int](Norm $f[6])
        }
    }
}

$tlRows = @($cells | Where-Object { $_.Id -match '^(P|N|R)' })
$fRows = @($cells | Where-Object { $_.Id -match '^F' })

Check 'TL_TABLE_ROWS' $expTL $tlRows.Count
Check 'F_TABLE_ROWS' $expF $fRows.Count
Check 'T_TABLE_ROWS' $expT $types.Count
Check 'ROWS_DERIVED_VS_TABLE' ($expTL + $expF) $cells.Count
Check 'NONVACUOUS_TABLE' $true (($cells.Count -gt 0) -and ($types.Count -gt 0))

# ---------- 4. per-row: provenance against measured .out, then recompute eq / chg / NC ----------
$changed = New-Object System.Collections.Generic.List[string]
$notCovered = New-Object System.Collections.Generic.List[string]
$regress = New-Object System.Collections.Generic.List[string]
$eqCount = 0; $changedEq = 0; $unchangedEq = 0
foreach ($c in $cells) {
    $isF = ($c.Id -match '^F')
    if ($isF) { $tlSrc = $tlFold; $mlSrc = $mlFold } else { $tlSrc = $tlX; $mlSrc = $mlX }

    $tlHit = $tlSrc[$c.Id]
    $tlOk = ($null -ne $tlHit) -and ($tlHit.Line -eq $c.Ln) -and ($tlHit.Value -eq $c.Before)
    RowCheck ("TL_PROV_" + $c.Id) $true $tlOk

    $mlHit = $mlSrc[$c.Id]
    $mlOk = ($null -ne $mlHit) -and ($mlHit.Line -eq $c.Ln) -and ($mlHit.Value -eq $c.Ml)
    RowCheck ("ML_PROV_" + $c.Id) $true $mlOk

    $eqComputed = ($c.After -eq $c.Ml)
    $isChanged = ($c.Before -ne $c.After)
    $ncComputed = ((-not $isChanged) -and (-not $eqComputed))

    RowCheck ("EQ_TOKEN_" + $c.Id) $eqComputed ($c.EqCol -eq 'Y')
    RowCheck ("CHG_TOKEN_" + $c.Id) $isChanged ($c.ChgCol -eq 'Y')
    RowCheck ("NC_TOKEN_" + $c.Id) $ncComputed ($c.NcCol -eq 'Y')

    if ($isChanged) { $changed.Add($c.Id) }
    if ($eqComputed) { $eqCount++; if ($isChanged) { $changedEq++ } else { $unchangedEq++ } }
    if ($ncComputed) { $notCovered.Add($c.Id) }
    if ($isChanged -and (-not $eqComputed)) { $regress.Add($c.Id) }
}
foreach ($t in $types) {
    $th = $tlFold[$t.Id]; $mh = $mlFold[$t.Id]
    $provOk = ($null -ne $th) -and ($null -ne $mh) -and ($th.Line -eq $t.Ln) -and ($mh.Line -eq $t.Ln) -and ($th.Value -eq $t.Tl) -and ($mh.Value -eq $t.Ml)
    RowCheck ("T_PROV_" + $t.Id) $true $provOk
    RowCheck ("T_EQ_TOKEN_" + $t.Id) ($t.Tl -eq $t.Ml) ($t.EqCol -eq 'Y')
}

Check 'REGRESSION_COUNT' 0 $regress.Count
if ($regress.Count -gt 0) { Write-Output ("REGRESSION_IDS={0}" -f ($regress -join ',')) }
Check 'ROW_ASSERT_COUNT' ($cells.Count * 5 + $types.Count * 2) $script:RowAsserts

Write-Output ("CHANGED_COUNT={0}" -f $changed.Count)
Write-Output ("CHANGED_IDS={0}" -f ($changed -join ','))
Write-Output ("EQ_ML_COUNT={0}" -f $eqCount)
Write-Output ("UNCHANGED_COUNT={0}" -f ($cells.Count - $changed.Count))
Write-Output ("NOT_COVERED_COUNT={0}" -f $notCovered.Count)
Write-Output ("NOT_COVERED_IDS={0}" -f ($notCovered -join ','))

# ---------- 5. identities (one line each, all runtime-derived) ----------
Check 'IDENT_ROWS' $cells.Count ($expTL + $expF)
Check 'IDENT_EQ_ML_SET' $eqCount ($changedEq + $unchangedEq)
Check 'IDENT_ROWS_DECOMP' $cells.Count ($eqCount + $notCovered.Count)
Check 'IDENT_CHANGED_SUBSET_OF_EQ_ML' $changed.Count $changedEq
Check 'IDENT_NC_IS_NOT_EQ_ML' $notCovered.Count ($cells.Count - $eqCount)
Check 'IDENT_UNCHANGED' ($cells.Count - $changed.Count) ($unchangedEq + ($cells.Count - $eqCount))
Write-Output ("IDENT_ROWS|ROWS={0}|TL={1}+F={2}" -f $cells.Count, $expTL, $expF)
Write-Output ("IDENT_EQ_ML_SET|EQ_ML={0}|CHANGED_AND_EQ_ML={1}+UNCHANGED_AND_EQ_ML={2}" -f $eqCount, $changedEq, $unchangedEq)
Write-Output ("IDENT_ROWS_DECOMP|ROWS={0}|EQ_ML={1}+NC={2}" -f $cells.Count, $eqCount, $notCovered.Count)
Write-Output ("IDENT_CHANGED_SUBSET_OF_EQ_ML|CHANGED={0}|OF_WHICH_EQ_ML={1}|SUBSET={2}" -f $changed.Count, $changedEq, ($changed.Count -eq $changedEq))
Write-Output ("IDENT_REGRESSION|CHANGED_AND_NOT_EQ_ML={0}" -f $regress.Count)

# ---------- 6. pre-baseline: :713-727 segment must still be byte-identical ----------
if ($SkipSegment) {
    Write-Output 'SEG_713_727|SKIPPED_BY_SWITCH=True'
}
elseif (Test-Path $segPre) {
    $b = [System.IO.File]::ReadAllBytes($timesRs)
    $starts = New-Object System.Collections.Generic.List[int]
    $starts.Add(0)
    for ($i = 0; $i -lt $b.Length; $i++) { if ($b[$i] -eq 10) { $starts.Add($i + 1) } }
    $s = $starts[712]; $e = $starts[727]
    $len = $e - $s
    $seg = New-Object byte[] $len
    [Array]::Copy($b, $s, $seg, 0, $len)
    $pre = [System.IO.File]::ReadAllBytes($segPre)
    $same = ($seg.Length -eq $pre.Length)
    if ($same) { for ($k = 0; $k -lt $seg.Length; $k++) { if ($seg[$k] -ne $pre[$k]) { $same = $false; break } } }
    $segSha = (Get-FileHash -InputStream (New-Object System.IO.MemoryStream(, $seg)) -Algorithm SHA256).Hash
    Write-Output ("SEG_713_727|PRE_BYTES={0}|NOW_BYTES={1}|NOW_SHA={2}|BYTE_IDENTICAL={3}" -f $pre.Length, $seg.Length, $segSha, $same)
    Check 'SEG_713_727_UNCHANGED' $true $same
}
else {
    Write-Output ("SEG_713_727|PRE_FILE_MISSING={0}" -f $segPre)
    $fail.Add('SEG_PRE_MISSING')
}

# ---------- 7. assertion accounting (counted, then asserted) ----------
$total = $script:RowAsserts + $script:GlobalChecks
Write-Output ("ASSERT_DECOMP|TOTAL={0}|ROW_ASSERTS={1}|GLOBAL_CHECKS={2}" -f $total, $script:RowAsserts, $script:GlobalChecks)
$decompOk = ($total -eq ($cells.Count * 5 + $types.Count * 2 + $script:GlobalChecks))
Write-Output ("ASSERT_IDENTITY|TOTAL={0}|EXPECT=VALUE_ROWS({1})*5+T_ROWS({2})*2+GLOBAL({3})={4}|ASSERT={5}" -f $total, $cells.Count, $types.Count, $script:GlobalChecks, ($cells.Count * 5 + $types.Count * 2 + $script:GlobalChecks), $decompOk)
if (-not $decompOk) { $fail.Add('ASSERT_IDENTITY') }

if ($fail.Count -gt 0) {
    Write-Output ("VERDICT=ABORT|FAILED_CHECKS={0}" -f ($fail -join ','))
    exit 1
}
Write-Output 'VERDICT=PASS'
exit 0
