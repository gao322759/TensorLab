# r13_run_extra.ps1 -- supplementary (post-window) runs:
#  (a) r13_fprintf_empty  -> attribute the C2 abort to the implementation or to my probe
#  (b) tl_crossrun_A2/B2  -> discriminating cross-run design (set-then-SILENT-then-read)
#  (c) tl_crossrun_C1 then C2b -> state C repaired probe (guarded %s), two separate processes
#  (d) MATLAB ml_fprintf_empty -> ground truth for the same %s-with-empty-char question
# ASCII-only script. The TL exe is always a parameter.
param([Parameter(Mandatory=$true)][string]$Exe)
if (-not (Test-Path $Exe)) { 'MISSING_EXE|' + $Exe; exit 3 }

$review = Split-Path $PSScriptRoot -Parent
$l5raw = Join-Path $review '2026-12-11-l5-field-assign-autocreate\raw'
$ml = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'

$fi = Get-Item $Exe
'EXTRA_EXE|' + $fi.Name + '|' + $fi.Length + ' B|' + (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash + '|' + $fi.LastWriteTime.ToString('yyyy-MM-ddTHH:mm:ss.fffffff')

function Invoke-Tl {
    param([string]$Base)
    $src = Join-Path $PSScriptRoot ($Base + '.m')
    if (-not (Test-Path $src)) { 'SKIP|' + $Base + '|MISSING_SCRIPT'; return }
    $out = Join-Path $PSScriptRoot ($Base + '_r13b.out.txt')
    $err = Join-Path $PSScriptRoot ($Base + '_r13b.err.txt')
    $p = Start-Process -FilePath $Exe -ArgumentList @('run', ($Base + '.m'), '--timeout-ms', '60000') -WorkingDirectory $PSScriptRoot -Wait -PassThru -NoNewWindow -RedirectStandardOutput $out -RedirectStandardError $err
    $ob = 0; $osha = 'ABSENT'
    if (Test-Path $out) { $ob = (Get-Item $out).Length; $osha = (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash }
    $eb = 0; $esha = 'ABSENT'
    if (Test-Path $err) { $eb = (Get-Item $err).Length; $esha = (Get-FileHash -LiteralPath $err -Algorithm SHA256).Hash }
    'PROBE2|' + $Base + '|EXIT=' + $p.ExitCode + '|OUT_BYTES=' + $ob + '|OUT_SHA256=' + $osha + '|ERR_BYTES=' + $eb + '|ERR_SHA256=' + $esha
    if (Test-Path $out) { foreach ($l in (Get-Content -LiteralPath $out)) { '  O|' + $l } }
    if (Test-Path $err) { foreach ($l in (Get-Content -LiteralPath $err)) { '  E|' + $l } }
}

Invoke-Tl -Base 'r13_fprintf_empty'
Invoke-Tl -Base 'tl_crossrun_A2'
Invoke-Tl -Base 'tl_crossrun_B2'
Invoke-Tl -Base 'tl_crossrun_C1'
Invoke-Tl -Base 'tl_crossrun_C2b'

if (Test-Path $ml) {
    $mout = Join-Path $l5raw 'ml_fprintf_empty.out.txt'
    $merr = Join-Path $l5raw 'ml_fprintf_empty.err.txt'
    $p2 = Start-Process -FilePath $ml -ArgumentList @('-batch', 'ml_fprintf_empty') -WorkingDirectory $l5raw -Wait -PassThru -NoNewWindow -RedirectStandardOutput $mout -RedirectStandardError $merr
    'MATLAB|EXIT=' + $p2.ExitCode
    if (Test-Path $mout) { foreach ($l in (Get-Content -LiteralPath $mout)) { '  M|' + $l } }
    if (Test-Path $merr) { foreach ($l in (Get-Content -LiteralPath $merr)) { '  ME|' + $l } }
} else {
    'MATLAB|MISSING|' + $ml
}
'EXTRA_DONE'
