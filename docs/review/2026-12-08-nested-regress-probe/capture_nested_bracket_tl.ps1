# Capture TL results for the nested-brace / bracket-in-cell grids on one exe.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$nbDir = (Resolve-Path (Join-Path $here '..\2026-12-08-cell-nested-brace-precheck')).Path
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) {
    throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha)
}
$u = New-Object System.Text.UTF8Encoding($false)

$cases = @(
    @{ d = $nbDir; n = 'n1_var_brace_nospace' },
    @{ d = $nbDir; n = 'n1b_cell_var_brace_nospace' },
    @{ d = $nbDir; n = 'n2_comma_nested' },
    @{ d = $nbDir; n = 'n3_number_brace_nospace' },
    @{ d = $nbDir; n = 'n4_index_control' },
    @{ d = $nbDir; n = 'm1_matrix_then_cells' },
    @{ d = $nbDir; n = 'm2_alternating' },
    @{ d = $here;  n = 'p1_leading_nested_only' },
    @{ d = $here;  n = 'p2_nested_then_matrix' },
    @{ d = $here;  n = 'p3_nested_then_bracket3' },
    @{ d = $here;  n = 'p4_matrix_only' },
    @{ d = $here;  n = 'p5_full_m2' },
    @{ d = $here;  n = 'p6_nested_then_num' },
    @{ d = $here;  n = 'p7_matrix_then_nested' },
    @{ d = $here;  n = 'p8_num_then_matrix' },
    @{ d = $here;  n = 'p9_str_then_matrix' },
    @{ d = $here;  n = 'p10_matrix_then_matrix' },
    @{ d = $here;  n = 'p11_num_then_bracket1' }
)

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta exe=' + $Exe)
$rows.Add('#meta exe_sha256=' + $exeSha)
$rows.Add('#meta exe_bytes=' + (Get-Item -LiteralPath $Exe).Length)
$rows.Add('case	exit	stdout_joined	stderr_first	dir')
foreach ($c in $cases) {
    $file = Join-Path $c.d ($c.n + '.m')
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = 'run "' + $file + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $u
    $psi.StandardErrorEncoding = $u
    $psi.WorkingDirectory = (Resolve-Path (Join-Path $here '..\..\..')).Path
    $p = [System.Diagnostics.Process]::Start($psi)
    $soT = $p.StandardOutput.ReadToEndAsync()
    $seT = $p.StandardError.ReadToEndAsync()
    $p.WaitForExit()
    $soL = @($soT.Result -split "`r?`n" | Where-Object { $_ -ne '' })
    $seL = @($seT.Result -split "`r?`n" | Where-Object { $_ -ne '' })
    $se1 = ''
    foreach ($x in $seL) { if ($x -notmatch '^\[VM ') { $se1 = $x; break } }
    $rows.Add($c.n + "`t" + $p.ExitCode + "`t" + ($soL -join ' || ') + "`t" + $se1 + "`t" + (Split-Path $c.d -Leaf))
}
$out = Join-Path $here ('tl_nested_bracket_' + $Tag + '.tsv')
[System.IO.File]::WriteAllLines($out, $rows, $u)
$rows | ForEach-Object { $_ }
('tsv=' + $out)
