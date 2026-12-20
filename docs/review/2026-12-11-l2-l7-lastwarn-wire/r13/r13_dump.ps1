# r13_dump.ps1 -- print the raw out/err of the 12 r13 probe invocations (ASCII-only script).
$names = @(
    'gate_lastwarn_cells_r13',
    'tl_lastwarn_semantics_r13',
    'tl_l05_r13',
    'tl_warn_only_r13',
    'tl_warn_edge_r13',
    'report_warnings_probe_r13',
    'L05-A1_r13',
    'L05-A2_r13',
    'tl_crossrun_A_r13',
    'tl_crossrun_B_r13',
    'tl_crossrun_C1_r13',
    'tl_crossrun_C2_r13'
)
foreach ($n in $names) {
    $o = Join-Path $PSScriptRoot ($n + '.out.txt')
    $e = Join-Path $PSScriptRoot ($n + '.err.txt')
    '=== ' + $n + ' | OUT ==='
    if (Test-Path $o) { foreach ($l in (Get-Content -LiteralPath $o)) { ' O|' + $l } } else { ' O|ABSENT' }
    '=== ' + $n + ' | ERR ==='
    if (Test-Path $e) { foreach ($l in (Get-Content -LiteralPath $e)) { ' E|' + $l } } else { ' E|ABSENT' }
}
