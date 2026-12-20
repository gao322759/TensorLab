# Compare before (3EFAC5A2, pre-fix) vs after (016B163E, this batch) for the
# cell-literal-with-bracket grids, and classify: unchanged / regressed / fixed.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [string]$Before = 'tl_nested_bracket_before_3efac5a2.tsv',
    [string]$After  = 'tl_nested_bracket_after_016b163e.tsv',
    [string]$Out    = 'nested_bracket_before_after_20261208.tsv'
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$u = New-Object System.Text.UTF8Encoding($false)

function Load-Tsv([string]$p) {
    $h = @{}
    foreach ($ln in [System.IO.File]::ReadAllLines((Join-Path $here $p))) {
        if ($ln -like '#meta*' -or $ln -like ('case' + [char]9 + '*') -or $ln.Trim() -eq '') { continue }
        $f = $ln -split "`t"
        $h[$f[0]] = @{ exit = $f[1]; so = $f[2]; se = $f[3] }
    }
    return $h
}

$b = Load-Tsv $Before
$a = Load-Tsv $After

# MATLAB truth for these grids, from matlab_cell_bracket_truth.out.txt (R2026a).
$truth = @{
    'm1_matrix_then_cells'  = 'size=1 3 numel=3 || e1 class=double numel=2 || e2 class=double numel=1 || e3 class=cell numel=2 || inner_size=1 2'
    'm2_alternating'        = 'size=1 3 numel=3 || e1 class=cell numel=2 || e2 class=double numel=2 || e3 class=cell numel=1'
    'p1_leading_nested_only'= 'size=1 1'
    'p2_nested_then_matrix' = 'size=1 2'
    'p3_nested_then_bracket3'= 'size=1 2'
    'p4_matrix_only'        = 'size=1 1'
    'p5_full_m2'            = 'size=1 3'
    'p6_nested_then_num'    = 'size=1 2'
    'p7_matrix_then_nested' = 'size=1 2'
    'p8_num_then_matrix'    = 'size=1 2'
    'p9_str_then_matrix'    = 'size=1 2'
    'p10_matrix_then_matrix'= 'size=1 2'
    'p11_num_then_bracket1' = 'size=1 2'
}

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta compared_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta before_exe_sha=3EFAC5A29848FA63A35E6081B3DFFACE765333BD201AD084BB272C64825FC366 (pre-fix, 180771840 B, 05:35:16)')
$rows.Add('#meta after_exe_sha=016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE (this batch, 180771328 B, 06:47:39)')
$rows.Add('#meta truth=matlab_cell_bracket_truth.out.txt (MATLAB R2026a 26.1.0.3203278)')
$rows.Add('#meta verdict rule: before_ok+after_bad=regressed; before_bad+after_bad=unchanged; before_bad+after_ok=fixed; before_ok+after_ok=unchanged(ok)')
$rows.Add('case	before_exit	before_stdout	after_exit	after_stdout	matlab_truth	verdict')

$counts = @{ 'regressed' = 0; 'unchanged' = 0; 'unchanged(ok)' = 0; 'fixed' = 0 }
$order = @('n1_var_brace_nospace','n1b_cell_var_brace_nospace','n2_comma_nested','n3_number_brace_nospace','n4_index_control',
           'm1_matrix_then_cells','m2_alternating','p1_leading_nested_only','p2_nested_then_matrix','p3_nested_then_bracket3',
           'p4_matrix_only','p5_full_m2','p6_nested_then_num','p7_matrix_then_nested','p8_num_then_matrix','p9_str_then_matrix',
           'p10_matrix_then_matrix','p11_num_then_bracket1')
foreach ($n in $order) {
    $bb = $b[$n]; $aa = $a[$n]
    if ($null -eq $bb -or $null -eq $aa) { continue }
    $bOk = ($bb.exit -eq '0')
    $aOk = ($aa.exit -eq '0')
    if ($bOk -and -not $aOk) { $v = 'regressed'; $counts['regressed']++ }
    elseif (-not $bOk -and $aOk) { $v = 'fixed'; $counts['fixed']++ }
    elseif (-not $bOk -and -not $aOk) { $v = 'unchanged'; $counts['unchanged']++ }
    else { $v = 'unchanged(ok)'; $counts['unchanged(ok)']++ }
    $t = ''
    if ($truth.ContainsKey($n)) { $t = $truth[$n] }
    $rows.Add($n + "`t" + $bb.exit + "`t" + $bb.so + "`t" + $aa.exit + "`t" + $aa.so + "`t" + $t + "`t" + $v)
}
[System.IO.File]::WriteAllLines((Join-Path $here $Out), $rows, $u)
$rows | ForEach-Object { $_ }
('summary: regressed=' + $counts['regressed'] + ' unchanged=' + $counts['unchanged'] + ' unchanged(ok)=' + $counts['unchanged(ok)'] + ' fixed=' + $counts['fixed'])
('tsv=' + (Join-Path $here $Out))
if ($counts['regressed'] -gt 0) { exit 1 } else { exit 0 }
