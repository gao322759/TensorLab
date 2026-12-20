# P5 behaviour-level recheck for the DEBUG-LEAK text fix (20 cells).
# PREPARED BUT NOT RUN (Leader 07:39: write to disk, do not execute).
# Read-only w.r.t. sources; runs the FINAL exe only, via capture_tl_run.ps1.
# ASCII only (PS 5.1 reads .ps1 as ANSI). Anchors on $PSScriptRoot (pitfall 81).
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag,
    [int]$TimeoutMs = 180000
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$capture = Join-Path $here 'capture_tl_run.ps1'
if (-not (Test-Path $capture)) { throw ('missing ' + $capture) }

# --- the 20 cells: 5 functions x 4 variants (char/string/cell/sparse) ---
$cells20 = @(
    'dl_bandwidth','dx_bw_string','dx_bw_cell','dz_bw_sparse',
    'dl_ishermitian','dx_ih_string','dx_ih_cell','dz_ih_sparse',
    'dl_issymmetric','dx_is_string','dx_is_cell','dz_is_sparse',
    'dl_symrcm','dx_symrcm_string','dx_symrcm_cell','dz_symrcm_sparse',
    'dl_isdiag','dx_isdiag_string','dx_isdiag_cell','dz_isdiag_sparse'
)
if ($cells20.Count -ne 20) { throw ('cell list must be 20, got ' + $cells20.Count) }

# --- expectation layers (see P5-CASES-EXPECT.md; nothing derived here) ---
$expectB = @{
    dl_bandwidth='char'; dx_bw_string='string'; dx_bw_cell='cell'; dz_bw_sparse='double'
    dl_ishermitian='char'; dz_ih_sparse='double'
    dl_issymmetric='char'; dz_is_sparse='double'
    dl_symrcm='char'; dz_symrcm_sparse='double'
    dl_isdiag='char'
}
$aOnly = @('dx_ih_string','dx_ih_cell','dx_is_string','dx_is_cell',
           'dx_symrcm_string','dx_symrcm_cell','dx_isdiag_string','dx_isdiag_cell')
$expectOk = @{ dz_isdiag_sparse = '1' }
$banned = @('CharArray(', 'CharArray {', 'Cell(', 'CellArray {', 'String(', 'Tensor(', 'Num(', 'SparseTensor(')

# --- precondition: exe identity (only sha is trusted) ---
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) {
    throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha)
}

# --- 0) source side: "unsupported input type {:?}" must be 0 in the 5 files ---
$struct = Join-Path $here '..\..\..\third_party\runmat\runmat-runtime\src\builtins\math\linalg\structure'
$srcFiles = @('bandwidth.rs','ishermitian.rs','issymmetric.rs','symrcm.rs','diagonal_triangular.rs')
$srcResidue = 0
$srcDetail = New-Object System.Collections.Generic.List[string]
foreach ($f in $srcFiles) {
    $p = Join-Path $struct $f
    $n = (Select-String -LiteralPath $p -Pattern 'unsupported input type \{\:\?\}' -AllMatches).Count
    $srcResidue += $n
    $srcDetail.Add($f + '=' + $n)
}

# --- 1) run the 20 cells (one process per cell, inside capture_tl_run.ps1) ---
$out = & 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -NoProfile -ExecutionPolicy Bypass `
    -File $capture -Exe $Exe -ExpectSha256 $ExpectSha256 -Tag ($Tag + '_p5') `
    -Cases ($cells20 -join ',') -TsvName ('tl_' + $Tag + '_p5_20.tsv') -TimeoutMs $TimeoutMs

$tsv = Join-Path $here ('tl_' + $Tag + '_p5_20.tsv')
$rows = @{}
foreach ($l in [System.IO.File]::ReadAllLines($tsv)) {
    if ($l.StartsWith('#')) { continue }
    $c = $l.Split("`t")
    if ($c.Count -lt 7) { continue }
    if ($c[0] -eq 'case') { continue }
    $rows[$c[0]] = $c
}

$log = New-Object System.Collections.Generic.List[string]
$log.Add('#P5 debug-leak 20 cells  at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$log.Add('#meta exe=' + $Exe)
$log.Add('#meta exe_sha256=' + $exeSha)
$log.Add('#meta exe_bytes=' + (Get-Item -LiteralPath $Exe).Length)
$log.Add('#meta tag=' + $Tag)
$log.Add('#src residue unsupported_input_type_debug=' + $srcResidue + '  (' + ($srcDetail -join ' ') + ')')
$fail = 0
$pass = 0

foreach ($k in $cells20) {
    if (-not $rows.ContainsKey($k)) { $log.Add('MISSING ' + $k); $fail++; continue }
    $r = $rows[$k]
    $errPath = Join-Path $here ('TL_' + $Tag + '_p5_' + $k + '.stderr.bin')
    $txt = if (Test-Path $errPath) { [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($errPath)) } else { '' }
    $clean = (($txt -split "`n") | Where-Object { $_ -notmatch '^\[VM [0-9.]+ ms\]$' }) -join ' '
    $bad = @()
    foreach ($b in $banned) { if ($clean.Contains($b)) { $bad += $b } }
    if ($bad.Count -eq 0) { $log.Add('A PASS  ' + $k + '  stderr_bytes=' + $r[3] + ' stderr_sha=' + $r[5].Substring(0,12)); $pass++ }
    else { $log.Add('A FAIL  ' + $k + '  debug_tokens=' + ($bad -join ',')); $fail++ }

    if ($expectB.ContainsKey($k)) {
        $want = ' ' + $expectB[$k]
        if ($clean.Contains($want + ';') -or $clean.Contains($want + ' ')) { $log.Add('B PASS  ' + $k + '  class=' + $expectB[$k]); $pass++ }
        else { $log.Add('B FAIL  ' + $k + '  missing class=' + $expectB[$k]); $fail++ }
    }
    if ($aOnly -contains $k) { $log.Add('B SKIP  ' + $k + '  A-only (truth not measured for this variant)') }
    if ($expectOk.ContainsKey($k)) {
        $soPath = Join-Path $here ('TL_' + $Tag + '_p5_' + $k + '.stdout.bin')
        $sot = if (Test-Path $soPath) { [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($soPath)).Trim() } else { '' }
        if ($sot -eq $expectOk[$k]) { $log.Add('D PASS  ' + $k + '  still succeeds=' + $sot); $pass++ }
        else { $log.Add('D FAIL  ' + $k + '  expected success=' + $expectOk[$k] + ' got=[' + $sot + ']'); $fail++ }
    }
}

if ($srcResidue -ne 0) { $log.Add('SRC FAIL  residue=' + $srcResidue); $fail++ } else { $log.Add('SRC PASS  residue=0'); $pass++ }

$log.Add('#summary pass=' + $pass + '  fail=' + $fail)
$outFile = Join-Path $here ('p5_verify_' + $Tag + '.txt')
[System.IO.File]::WriteAllLines($outFile, $log, (New-Object System.Text.UTF8Encoding($false)))
$log | ForEach-Object { $_ }
Write-Output ('P5 VERDICT=' + $(if ($fail -eq 0) { 'PASS' } else { 'FAIL' }) + '  wrote=' + $outFile)
if ($fail -gt 0) { exit 1 }
exit 0
