# Build the expectation TSV for the 12-grid imaginary-juxtaposition retest by
# TRANSCRIBING the MATLAB truth files (single source of truth), never by hand.
# The retest script reads this TSV; expectations must NOT live in the retest
# script itself (Leader 06:20 rule: do not put the ruler inside the subject).
# ASCII only (PS 5.1 reads .ps1 as ANSI); CJK paths are derived, never stored.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$truthMd = (Resolve-Path (Join-Path $here '..\2026-12-08-imag-juxt-truth-table.md')).Path
$srcA = Join-Path $here 'matlab_imag_juxt.out.txt'
$srcB = Join-Path $here 'matlab_imag_juxt2.out.txt'
$utf8 = New-Object System.Text.UTF8Encoding($false)

foreach ($p in @($truthMd, $srcA, $srcB)) {
    if (-not (Test-Path $p)) { throw "missing input: $p" }
}

function Get-CaseBlocks([string]$path) {
    $lines = [System.IO.File]::ReadAllLines($path)
    $res = @{}
    $cur = $null
    $acc = New-Object System.Collections.Generic.List[string]
    foreach ($ln in $lines) {
        if ($ln -match '^@CASE\s+(\S+)\s*$') {
            if ($null -ne $cur) { $res[$cur] = $acc.ToArray() }
            $cur = $Matches[1]
            $acc = New-Object System.Collections.Generic.List[string]
            continue
        }
        if ($ln -match '^@(DONE|MATLAB_VER|CASEDIR|ERR)\b') { continue }
        if ($null -ne $cur -and $ln -ne '') { $acc.Add($ln) }
    }
    if ($null -ne $cur) { $res[$cur] = $acc.ToArray() }
    return $res
}

$blocks = @{}
$hA = Get-CaseBlocks $srcA
foreach ($k in $hA.Keys) { $blocks[$k] = $hA[$k] }
$hB = Get-CaseBlocks $srcB
foreach ($k in $hB.Keys) { $blocks[$k] = $hB[$k] }

$shouldFix = @('i1_mat_one_minus2i', 'i5_mat_one_minus2i_3', 'i8_cell_one_minus2i')
$order = @(
    'i1_mat_one_minus2i', 'i2_mat_one_minus_space_2i', 'i3_mat_one_minus2', 'i4_mat_one_minus_space_2',
    'i5_mat_one_minus2i_3', 'i6_imag_only', 'i7_vars_nospace', 'i8_cell_one_minus2i',
    'i9_mat_one_minus2_star_i', 'i10_mat_bracket_2i_and_2_space_i', 'i11_vars_a_minus2_1_a_i', 'i12_mat_one_minus2_i_space'
)

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta generated_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta transcribed_from=docs\review\2026-12-08-imag-juxt-truth-table.md')
$rows.Add('#meta truth_md_sha256=' + (Get-FileHash -Algorithm SHA256 -Path $truthMd).Hash)
$rows.Add('#meta source_run_a=docs\review\2026-12-08-imag-juxt-precheck\matlab_imag_juxt.out.txt sha256=' + (Get-FileHash -Algorithm SHA256 -Path $srcA).Hash)
$rows.Add('#meta source_run_b=docs\review\2026-12-08-imag-juxt-precheck\matlab_imag_juxt2.out.txt sha256=' + (Get-FileHash -Algorithm SHA256 -Path $srcB).Hash)
$rows.Add('#meta matlab_version=26.1.0.3203278 (R2026a)')
$rows.Add('#meta normalization=before compare, rewrite token re=-0 to re=0 on BOTH sides (signed-zero display only; no other normalization allowed)')
$rows.Add('#meta buckets=should_fix(i1,i5,i8) must_not_change(the other 9) denominator=12')
$rows.Add('case	bucket	expected_line_count	expected_stdout_joined')

foreach ($c in $order) {
    if (-not $blocks.ContainsKey($c)) { throw "case missing in truth files: $c" }
    $b = $shouldFix -contains $c
    $bucket = 'must_not_change'
    if ($b) { $bucket = 'should_fix' }
    $arr = $blocks[$c]
    $rows.Add($c + "`t" + $bucket + "`t" + $arr.Count + "`t" + ($arr -join ' || '))
}

$out = Join-Path $here 'imag_juxt_12_expectations.tsv'
[System.IO.File]::WriteAllLines($out, $rows, $utf8)
'--- expectations built ---'
$rows | ForEach-Object { $_ }
('tsv=' + $out)
