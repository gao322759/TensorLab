# One-click verifier for the DEBUG-LEAK text fix.
# Requires: capture_tl_run.ps1 + the .m case files in the SAME directory + tl_regress_before.tsv (baseline).
# ASCII only (PS 5.1 reads .ps1 as ANSI).
# Assertions:
#   A. no stderr may contain Rust Debug tokens: CharArray( / Cell( / String( / Tensor( / Num(
#   B. each error case must contain its expected MATLAB class token (char / string / cell)
#   C. every rg_* legal-input case must be byte-identical to the pre-fix baseline (exit + stdout bytes + stdout sha256)
# Exit 0 only if A+B+C all pass.
param(
    [Parameter(Mandatory=$true)][string]$Repo,
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$capture = Join-Path $here 'capture_tl_run.ps1'
$baseline = Join-Path $here 'tl_regress_before.tsv'
if (-not (Test-Path $capture)) { throw ('missing ' + $capture) }
if (-not (Test-Path $baseline)) { throw ('missing baseline ' + $baseline) }
$errCases = 'dl_bandwidth,dx_bw_string,dx_bw_cell,dz_bw_sparse,dl_ishermitian,dx_ih_string,dx_ih_cell,dz_ih_sparse,dl_issymmetric,dx_is_string,dx_is_cell,dz_is_sparse,dl_symrcm,dx_symrcm_string,dx_symrcm_cell,dz_symrcm_sparse,dl_isdiag,dx_isdiag_string,dx_isdiag_cell,dz_isdiag_sparse,dl_cross,dx_cross_string,dx_cross_cell,dl_dot,dx_dot_struct,dl_det'
$rgCases = 'rg_bandwidth_ok,rg_ishermitian_ok,rg_issymmetric_ok,rg_symrcm_ok,rg_isdiag_ok,rg_cross_ok,rg_dot_ok,rg_det_ok'

$log = New-Object System.Collections.Generic.List[string]
$log.Add('#verify debug-leak text fix  at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$log.Add('#meta exe=' + $Exe)
$log.Add('#meta exe_sha256=' + (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash)
$log.Add('#meta tag=' + $Tag)

$out1 = & 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -NoProfile -ExecutionPolicy Bypass -File $capture -Exe $Exe -ExpectSha256 $ExpectSha256 -Tag ($Tag + '_err') -Cases $errCases -TsvName ('tl_' + $Tag + '_err.tsv')
$out2 = & 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -NoProfile -ExecutionPolicy Bypass -File $capture -Exe $Exe -ExpectSha256 $ExpectSha256 -Tag ($Tag + '_rg') -Cases $rgCases -TsvName ('tl_' + $Tag + '_rg.tsv')

function Read-Tsv([string]$p) {
    $rows = @{}
    foreach ($l in [System.IO.File]::ReadAllLines($p)) {
        if ($l.StartsWith('#')) { continue }
        $c = $l.Split("`t")
        if ($c.Count -lt 5) { continue }
        if ($c[0] -eq 'case') { continue }
        $rows[$c[0]] = $c
    }
    return $rows
}
$errRows = Read-Tsv (Join-Path $here ('tl_' + $Tag + '_err.tsv'))
$rgRows = Read-Tsv (Join-Path $here ('tl_' + $Tag + '_rg.tsv'))
$baseRows = Read-Tsv $baseline

$banned = @('CharArray(', 'CharArray {', 'Cell(', 'CellArray {', 'String(', 'Tensor(', 'Num(', 'SparseTensor(')
# Expected MATLAB class token per error case. NOTE: sparse routes through class_name_for_value
# -> SparseTensor::class_name() = numeric dtype class = "double" (runmat-value\src\array\sparse.rs:843),
# so the post-fix sparse wording is "unsupported input type double; ..." by construction, not by choice.
$expect = @{
    dl_bandwidth = 'char'; dx_bw_string = 'string'; dx_bw_cell = 'cell'; dz_bw_sparse = 'double'
    dl_ishermitian = 'char'; dz_ih_sparse = 'double'
    dl_issymmetric = 'char'; dz_is_sparse = 'double'
    dl_symrcm = 'char'; dz_symrcm_sparse = 'double'
    dl_isdiag = 'char'
    dl_cross = 'char'; dl_dot = 'char'; dl_det = 'char'
}
# --- PENDING TRUTH (Leader 05:34 ruling): A-only, no behaviour assertion yet ---
# These 8 cells are string/cell on ishermitian/issymmetric/symrcm/isdiag. MATLAB R2026a truth
# was NEVER measured for them (ml_truth_debugleak.m only covered bandwidth("a") / bandwidth({1})).
# A behaviour assertion on an INFERRED expectation could red-flag a correct TL, so they are
# judged on assertion A only (no Rust Debug token) until ml_truth_stringcell.m is run and the
# leader rules whether MATLAB actually errors. If MATLAB turns out NOT to error, the original
# "should error with class name" ruler is wrong and changing it needs USER approval, not ours.
$pendingTruth = @('dx_ih_string','dx_ih_cell','dx_is_string','dx_is_cell',
                  'dx_symrcm_string','dx_symrcm_cell','dx_isdiag_string','dx_isdiag_cell',
                  'dx_cross_string','dx_cross_cell','dx_dot_struct')
foreach ($p in $pendingTruth) { $log.Add('#meta pending_truth_A_only=' + $p) }
# Cases that must NOT error (behavior must not change): isdiag already accepts sparse.
$expectOk = @{ dz_isdiag_sparse = '1' }
$fail = 0
$pass = 0

# A + B on the error cases
foreach ($k in $errRows.Keys) {
    $errFile = Get-ChildItem -LiteralPath $here -Filter ('TL_' + $Tag + '_err_' + $k + '.stderr.bin')
    $txt = if ($errFile) { [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($errFile.FullName)) } else { '' }
    $clean = ($txt -split "`n") | Where-Object { $_ -notmatch '^\[VM [0-9.]+ ms\]$' }
    $body = ($clean -join ' ')
    $bad = @()
    foreach ($b in $banned) { if ($body.Contains($b)) { $bad += $b } }
    if ($bad.Count -gt 0) { $log.Add('A FAIL  ' + $k + '  debug_tokens=' + ($bad -join ',')); $fail++ }
    else { $log.Add('A PASS  ' + $k + '  no_debug_tokens'); $pass++ }
    if ($expect.ContainsKey($k)) {
        if ($body.Contains((' ' + $expect[$k] + ';')) -or $body.Contains((' ' + $expect[$k] + ' '))) { $log.Add('B PASS  ' + $k + '  has class=' + $expect[$k]); $pass++ }
        else { $log.Add('B FAIL  ' + $k + '  missing class=' + $expect[$k]); $fail++ }
    }
    if ($expectOk.ContainsKey($k)) {
        $so = Get-ChildItem -LiteralPath $here -Filter ('TL_' + $Tag + '_err_' + $k + '.stdout.bin')
        $sot = if ($so) { [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($so.FullName)).Trim() } else { '' }
        if ($sot -eq $expectOk[$k]) { $log.Add('D PASS  ' + $k + '  still succeeds=' + $sot); $pass++ }
        else { $log.Add('D FAIL  ' + $k + '  expected success=' + $expectOk[$k] + ' got=[' + $sot + ']'); $fail++ }
    }
}

# C on legal-input regression cases: byte-identical to baseline
foreach ($k in $rgRows.Keys) {
    if (-not $baseRows.ContainsKey($k)) { $log.Add('C SKIP  ' + $k + '  not in baseline'); continue }
    $a = $rgRows[$k]; $b = $baseRows[$k]
    $same = ($a[1] -eq $b[1]) -and ($a[2] -eq $b[2]) -and ($a[4] -eq $b[4])
    if ($same) { $log.Add('C PASS  ' + $k + '  exit=' + $a[1] + ' bytes=' + $a[2] + ' sha=' + $a[4].Substring(0, 12)); $pass++ }
    else { $log.Add('C FAIL  ' + $k + '  now exit=' + $a[1] + '/' + $a[2] + 'B/' + $a[4].Substring(0, 12) + '  was exit=' + $b[1] + '/' + $b[2] + 'B/' + $b[4].Substring(0, 12)); $fail++ }
}

$log.Add('#summary pass=' + $pass + '  fail=' + $fail)
$outFile = Join-Path $here ('verify_debugleak_' + $Tag + '.txt')
[System.IO.File]::WriteAllLines($outFile, $log, (New-Object System.Text.UTF8Encoding($false)))
$log | ForEach-Object { $_ }
Write-Output ('VERDICT=' + $(if ($fail -eq 0) { 'PASS' } else { 'FAIL' }) + '  wrote=' + $outFile)
if ($fail -gt 0) { exit 1 }
exit 0
