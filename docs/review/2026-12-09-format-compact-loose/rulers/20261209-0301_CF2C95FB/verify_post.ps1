# Post-fix verification for TL-L5-FORMAT-COMPACT-LOOSE.
# Criteria (see REPORT.md 4.4):
#   A: per cell, loose region must differ byte-wise from compact; lead(loose)-lead(compact)=1 and
#      trail(loose)-trail(compact)=1.
#   B: block cells (s02/s04) must match the R2026a triple exactly (loose 1/1/1, compact 0/0/0);
#      scalar cells must match at least in lead/trail and in gap for compact. Scalar GAP in loose is
#      EXEMPT because ruling item 3 (block vs inline scalar echo) is undecided -- exemption, not tolerance.
#   C: guard cells y01/y02 keep their precision text and spacing.
#   D: default mode must be byte-identical to explicit `format loose`; compact must have zero lead/trail blanks.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$Tag
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Get-Region([string]$text, [string]$marker) {
    $b = '===BEGIN ' + $marker + '==='
    $e = '===END ' + $marker + '==='
    $i = $text.IndexOf($b)
    if ($i -lt 0) { return $null }
    $start = $i + $b.Length
    $j = $text.IndexOf($e, $start)
    if ($j -lt 0) { return $null }
    return $text.Substring($start, $j - $start)
}

function Split-Lines([string]$body, [bool]$stripMarkerNewline) {
    $t = $body -replace "`r`n", "`n"
    if ($stripMarkerNewline -and $t.StartsWith("`n")) { $t = $t.Substring(1) }
    if ($t.EndsWith("`n")) { $t = $t.Substring(0, $t.Length - 1) }
    return ,$t.Split("`n")
}

function Tally([string]$body, [bool]$stripMarkerNewline) {
    $lines = Split-Lines $body $stripMarkerNewline
    $lead = 0
    while ($lead -lt $lines.Length -and $lines[$lead] -eq '') { $lead++ }
    # gap = blank lines STRICTLY BETWEEN two content lines. 2026-12-09 02:56 defect #4: the old
    # loop counted trailing blanks into gap as well, so any single-content-line output (a scalar
    # echoed inline as "ans = 2") reported gap=1 out of the SAME trailing newline that trail already
    # counted -- fake G=1 that happened to equal MATLAB's genuine block-form gap. Now the gap scan
    # must be followed by a non-empty line, otherwise the blanks belong to trail only.
    $gap = 0
    if ($lead -lt $lines.Length) {
        $k = $lead + 1
        while ($k -lt $lines.Length -and $lines[$k] -eq '') { $k++ }
        if ($k -lt $lines.Length) { $gap = $k - ($lead + 1) }
    }
    $trail = 0
    $m = $lines.Length - 1
    while ($m -ge 0 -and $lines[$m] -eq '') { $trail++; $m-- }
    return [pscustomobject]@{ Lead = $lead; Gap = $gap; Trail = $trail; Text = ($body -replace "`r`n", "`n") }
}

$blockCases = @('s02_mat2','s04_row','s07_two_blocks')
$scalarCases = @('s01_scalar','s03_pi','s05_tiny','s06_assign')
$cases = @('s01_scalar','s02_mat2','s03_pi','s04_row','s05_tiny','s06_assign','s07_two_blocks')
$matlab = @{
    default = [System.IO.File]::ReadAllText((Join-Path $here 'MATLAB_fmt_default_driver.stdout.bin'))
    compact = [System.IO.File]::ReadAllText((Join-Path $here 'MATLAB_fmt_compact_driver.stdout.bin'))
    loose   = [System.IO.File]::ReadAllText((Join-Path $here 'MATLAB_fmt_loose_driver.stdout.bin'))
}
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('case' + "`t" + 'mode' + "`t" + 'lead' + "`t" + 'gap' + "`t" + 'trail' + "`t" + 'matlab_lead' + "`t" + 'matlab_gap' + "`t" + 'matlab_trail' + "`t" + 'verdict')
$fails = New-Object System.Collections.Generic.List[string]

foreach ($c in $cases) {
    $tl = @{}
    foreach ($m in @('m0','mc','ml')) {
        $p = Join-Path $here ('TL_' + $Tag + '_' + $m + '_' + $c + '.stdout.bin')
        if (-not (Test-Path $p)) { throw ('missing TL bin: ' + $p) }
        $tl[$m] = Tally ([System.IO.File]::ReadAllText($p)) $false
    }
    $mb = Tally (Get-Region $matlab['loose'] $c) $true
    $mcp = Tally (Get-Region $matlab['compact'] $c) $true
    foreach ($pair in @(@('m0', $mb, 'loose'), @('ml', $mb, 'loose'), @('mc', $mcp, 'compact'))) {
        $key = $pair[0]
        $ref = $pair[1]
        $modeName = $pair[2]
        # MATCH_JUDGED = every judged dimension agrees. Never called "OK"/"pass" in the label, so the
        # word cannot drift into the report as a stronger claim than "these dimensions were checked".
        $verdict = 'MATCH_JUDGED'
        if ($tl[$key].Lead -ne $ref.Lead) { $verdict = 'FAIL_LEAD' }
        elseif ($tl[$key].Trail -ne $ref.Trail) { $verdict = 'FAIL_TRAIL' }
        $gapExempt = ($modeName -eq 'loose') -and ($scalarCases -contains $c)
        # The gap exemption must NEVER mask a lead/trail failure: downgrade to GAP_NOT_JUDGED only
        # when the row already matched on lead and trail.
        if ($gapExempt -and $tl[$key].Gap -ne $ref.Gap) {
            if ($verdict -eq 'MATCH_JUDGED') { $verdict = 'GAP_NOT_JUDGED' }
        } elseif (-not $gapExempt -and $tl[$key].Gap -ne $ref.Gap) {
            if ($verdict -eq 'MATCH_JUDGED') { $verdict = 'FAIL_GAP' }
        }
        if ($verdict -like 'FAIL*') { $fails.Add($c + '/' + $key + '/' + $modeName + ' -> ' + $verdict) }
        $rows.Add($c + "`t" + $modeName + '(' + $key + ')' + "`t" + $tl[$key].Lead + "`t" + $tl[$key].Gap + "`t" + $tl[$key].Trail + "`t" + $ref.Lead + "`t" + $ref.Gap + "`t" + $ref.Trail + "`t" + $verdict)
        ('{0,-18} {1,-16} TL {2}/{3}/{4}   MATLAB {5}/{6}/{7}   {8}' -f $c, ($modeName + '(' + $key + ')'), $tl[$key].Lead, $tl[$key].Gap, $tl[$key].Trail, $ref.Lead, $ref.Gap, $ref.Trail, $verdict)
    }
    # Criterion A: loose vs compact must differ, and differ by exactly one lead + one trail blank.
    if ($tl['ml'].Text -ceq $tl['mc'].Text) { $fails.Add($c + ' A: loose == compact') ; ('{0,-18} A FAIL loose==compact' -f $c) }
    elseif ((($tl['ml'].Lead - $tl['mc'].Lead) -ne 1) -or (($tl['ml'].Trail - $tl['mc'].Trail) -ne 1)) {
        $fails.Add($c + ' A: blank delta != 1')
        ('{0,-18} A FAIL blank delta lead={1} trail={2}' -f $c, ($tl['ml'].Lead - $tl['mc'].Lead), ($tl['ml'].Trail - $tl['mc'].Trail))
    } else { ('{0,-18} A MATCH (loose != compact, lead+1 trail+1)' -f $c) }
    # Criterion D: default must equal explicit loose byte for byte.
    if ($tl['m0'].Text -ceq $tl['ml'].Text) { ('{0,-18} D MATCH default == loose' -f $c) }
    else { $fails.Add($c + ' D: default != loose'); ('{0,-18} D FAIL default != loose' -f $c) }
    if ($tl['mc'].Lead -ne 0 -or $tl['mc'].Trail -ne 0) {
        $fails.Add($c + ' D: compact has blanks')
        ('{0,-18} D FAIL compact lead={1} trail={2}' -f $c, $tl['mc'].Lead, $tl['mc'].Trail)
    }
}

# Criterion C: guard cells (spacing must survive a precision change, precision must survive spacing).
$guard = [System.IO.File]::ReadAllText((Join-Path $here 'MATLAB_fmt_guard_driver.stdout.bin'))
$g1 = Tally (Get-Region $guard 'y01_compact_then_long') $true
$g2 = Tally (Get-Region $guard 'y02_loose_then_short') $true
foreach ($m in @('mc','ml')) {
    $p1 = Join-Path $here ('TL_' + $Tag + '_' + $m + '_y01_compact_then_long.stdout.bin')
    $p2 = Join-Path $here ('TL_' + $Tag + '_' + $m + '_y02_loose_then_short.stdout.bin')
    if ((Test-Path $p1) -and (Test-Path $p2)) {
        $t1 = Tally ([System.IO.File]::ReadAllText($p1)) $false
        $t2 = Tally ([System.IO.File]::ReadAllText($p2)) $false
        ('guard {0}: y01 TL {1}/{2}/{3} (MATLAB {4}/{5}/{6}) ; y02 TL {7}/{8}/{9} (MATLAB {10}/{11}/{12})' -f $m, $t1.Lead, $t1.Gap, $t1.Trail, $g1.Lead, $g1.Gap, $g1.Trail, $t2.Lead, $t2.Gap, $t2.Trail, $g2.Lead, $g2.Gap, $g2.Trail)
        # Criterion C, asserted (not just printed): `format compact` / `format loose` must not touch
        # the precision axis, and `format long` / `format short` must not touch the spacing axis.
        if ($t1.Text -notmatch '3\.14159265358979') { $fails.Add('y01/' + $m + ' C: long precision lost'); ('guard {0}: y01 C FAIL long precision lost' -f $m) }
        if (($t1.Lead -ne $g1.Lead) -or ($t1.Trail -ne $g1.Trail)) { $fails.Add('y01/' + $m + ' C: compact spacing != MATLAB'); ('guard {0}: y01 C FAIL compact spacing TL {1}/{2} vs MATLAB {3}/{4}' -f $m, $t1.Lead, $t1.Trail, $g1.Lead, $g1.Trail) }
        if ($t2.Text -notmatch '3\.1416') { $fails.Add('y02/' + $m + ' C: short precision lost'); ('guard {0}: y02 C FAIL short precision lost' -f $m) }
        if (($t2.Lead -ne $g2.Lead) -or ($t2.Trail -ne $g2.Trail)) { $fails.Add('y02/' + $m + ' C: loose spacing != MATLAB'); ('guard {0}: y02 C FAIL loose spacing TL {1}/{2} vs MATLAB {3}/{4}' -f $m, $t2.Lead, $t2.Trail, $g2.Lead, $g2.Trail) }
        # y02 carries the same undecided-scalar gap exemption as the loose scalar rows.
        if (($t2.Gap -ne $g2.Gap) -and ($t2.Lead -eq $g2.Lead) -and ($t2.Trail -eq $g2.Trail)) { ('guard {0}: y02 GAP_NOT_JUDGED (scalar gap, ruling item 3 undecided)' -f $m) }
    }
}

('--- failures: ' + $fails.Count)
$fails | ForEach-Object { '  ' + $_ }
# Summary counters. A cell whose only open dimension is GAP_NOT_JUDGED counts as NOT JUDGED,
# NEVER as PASS: an unjudged dimension must stay open in the closing account.
# Hard constraint: judged_pass + not_judged + fail MUST equal the row count (cells x modes).
# If the three buckets do not add up to the denominator, at least one row fell through every
# bucket -- that is reported as MISMATCH and must be flagged red in the report, never rounded away.
$passCount = 0
$notJudgedCount = 0
$failCount = 0
$otherCount = 0
$rowCount = 0
foreach ($r in $rows) {
    # Tab check must not be written as a single-quoted wildcard: a backtick inside a -like pattern
    # is an escape char, so '*`t*' silently matched "any row containing the letter t" and dropped
    # every row without one (rows=13 of 21 on the 2026-12-09 dry run). Use the real char code.
    if ($r.IndexOf([char]9) -lt 0) { continue }
    $cols = $r.Split("`t")
    $verdict = $cols[$cols.Length - 1]
    if ($verdict -eq 'verdict') { continue }
    $rowCount++
    if ($verdict -eq 'MATCH_JUDGED') { $passCount++ }
    elseif ($verdict -eq 'GAP_NOT_JUDGED') { $notJudgedCount++ }
    elseif ($verdict -like 'FAIL*') { $failCount++ }
    else { $otherCount++ }
}
$expected = $cases.Count * 3
$bucketSum = $passCount + $notJudgedCount + $failCount + $otherCount
('SUMMARY judged_pass=' + $passCount + '  not_judged=' + $notJudgedCount + '  fail=' + $failCount + '  unclassified=' + $otherCount + '  (not_judged is NOT a pass)')
('DENOMINATOR rows=' + $rowCount + '  expected=' + $expected + '  bucket_sum=' + $bucketSum + '  MISMATCH=' + (($bucketSum -ne $rowCount) -or ($rowCount -ne $expected)))
[System.IO.File]::WriteAllLines((Join-Path $here ('fmt_gap_tally_' + $Tag + '.tsv')), $rows, $utf8)
