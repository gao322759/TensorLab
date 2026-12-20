# xchk_run.ps1 -- independent recheck driver for cells X1..X4 (L5 field-assign autocreate).
# ASCII-only on purpose (ps1 is read as ANSI). No hardcoded non-ASCII path: raw dir = $PSScriptRoot.
# Each cell: own script xchk_tN.m -> own outputs xchk_tN.out.bin / xchk_tN.err.bin (never touches fb2/fb3).
param([string[]]$Cells = @('xchk_t1','xchk_t2','xchk_t3','xchk_t4'))

$raw = $PSScriptRoot
$ml = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
if (-not (Test-Path $ml)) { 'MISSING_MATLAB'; exit 9 }

$cells = $Cells
$expect = @{}
$expect['xchk_t1'] = 6
$expect['xchk_t2'] = 7
$expect['xchk_t3'] = 6
$expect['xchk_t4'] = 4

foreach ($t in $cells) {
    $out = Join-Path $raw ($t + '.out.bin')
    $err = Join-Path $raw ($t + '.err.bin')
    if (Test-Path $out) { Remove-Item $out -Force }
    if (Test-Path $err) { Remove-Item $err -Force }

    $p = Start-Process -FilePath $ml -ArgumentList @('-batch', $t) -WorkingDirectory $raw -Wait -PassThru -NoNewWindow -RedirectStandardOutput $out -RedirectStandardError $err

    $fi  = Get-Item $out
    $sha = (Get-FileHash $out -Algorithm SHA256).Hash
    $bytes = [IO.File]::ReadAllBytes($out)

    $bom = 0
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191) { $bom = 1 }

    $lines = @(Get-Content -LiteralPath $out)
    $na = 0
    foreach ($ln in $lines) { if ($ln.StartsWith('ASSERT|')) { $na = $na + 1 } }

    $lf = 0
    $cr = 0
    foreach ($b in $bytes) {
        if ($b -eq 10) { $lf = $lf + 1 }
        if ($b -eq 13) { $cr = $cr + 1 }
    }
    $bareLf = $lf - $cr

    $exp = $expect[$t]
    $verdict = 'MISMATCH'
    if ($na -eq $exp) { $verdict = 'MATCH' }

    'CELL|' + $t + '|EXIT=' + $p.ExitCode + '|BYTES=' + $fi.Length + '|SHA256=' + $sha + '|LINES=' + $lines.Count + '|LF=' + $lf + '|CR=' + $cr + '|BARE_LF_IF_PAIRED=' + $bareLf + '|BOM=' + $bom + '|EXPECT_N=' + $exp + '|ACTUAL_N=' + $na + '|' + $verdict
    foreach ($ln in $lines) { '  TXT|' + $ln }

    $errLen = 0
    if (Test-Path $err) { $errLen = (Get-Item $err).Length }
    '  ERRB|' + $t + '|BYTES=' + $errLen
}
