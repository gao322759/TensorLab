# r13_run_ml.ps1 -- TL side and MATLAB side of the same "empty char into %s" question.
# ASCII-only. TL exe is a parameter. MATLAB dir derived by walking up from the r13 folder:
#   r13 -> lastwarn-wire -> review -> then 2026-12-11-l5-field-assign-autocreate\raw
param([Parameter(Mandatory=$true)][string]$Exe)
$review  = Split-Path $PSScriptRoot -Parent          # ...\docs\review\2026-12-11-l2-l7-lastwarn-wire
$revroot = Split-Path $review -Parent                # ...\docs\review
$l5raw   = Join-Path $revroot '2026-12-11-l5-field-assign-autocreate\raw'
$ml = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'

'MLDRV|SCRIPTROOT=' + $PSScriptRoot
'MLDRV|REVIEW=' + $review
'MLDRV|L5RAW=' + $l5raw
'MLDRV|L5RAW_EXISTS=' + (Test-Path $l5raw)
'MLDRV|MATLAB_EXISTS=' + (Test-Path $ml)

# TL side
$out = Join-Path $PSScriptRoot 'r13_fprintf_empty2_r13b.out.txt'
$err = Join-Path $PSScriptRoot 'r13_fprintf_empty2_r13b.err.txt'
$p = Start-Process -FilePath $Exe -ArgumentList @('run','r13_fprintf_empty2.m','--timeout-ms','60000') -WorkingDirectory $PSScriptRoot -Wait -PassThru -NoNewWindow -RedirectStandardOutput $out -RedirectStandardError $err
'PROBE3|r13_fprintf_empty2|EXIT=' + $p.ExitCode + '|OUT_BYTES=' + (Get-Item $out).Length + '|OUT_SHA256=' + (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash + '|ERR_BYTES=' + (Get-Item $err).Length + '|ERR_SHA256=' + (Get-FileHash -LiteralPath $err -Algorithm SHA256).Hash
foreach ($l in (Get-Content -LiteralPath $out)) { '  O|' + $l }
foreach ($l in (Get-Content -LiteralPath $err)) { '  E|' + $l }

# MATLAB side
if ((Test-Path $ml) -and (Test-Path $l5raw)) {
    $mout = Join-Path $l5raw 'ml_fprintf_empty2.out.txt'
    $merr = Join-Path $l5raw 'ml_fprintf_empty2.err.txt'
    $p2 = Start-Process -FilePath $ml -ArgumentList @('-batch','ml_fprintf_empty2') -WorkingDirectory $l5raw -Wait -PassThru -NoNewWindow -RedirectStandardOutput $mout -RedirectStandardError $merr
    'MLPROBE|ml_fprintf_empty2|EXIT=' + $p2.ExitCode + '|OUT_BYTES=' + (Get-Item $mout).Length + '|OUT_SHA256=' + (Get-FileHash -LiteralPath $mout -Algorithm SHA256).Hash + '|ERR_BYTES=' + (Get-Item $merr).Length + '|ERR_SHA256=' + (Get-FileHash -LiteralPath $merr -Algorithm SHA256).Hash
    foreach ($l in (Get-Content -LiteralPath $mout)) { '  M|' + $l }
    foreach ($l in (Get-Content -LiteralPath $merr)) { '  ME|' + $l }
} else {
    'MLPROBE|SKIPPED|precondition_failed'
}
'MLDRV_DONE'
