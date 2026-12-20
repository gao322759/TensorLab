# r13_run_all.ps1 -- one-shot driver for the r13 frozen-anchor replay of the lastwarn judge set.
# ASCII-only on purpose (ps1 is read as ANSI by Windows PowerShell 5.1).
# The exe is ALWAYS a parameter: nothing here hardcodes an anchor name, and nothing in the .m
# probes hardcodes one either, so the same driver replays on any frozen anchor triple.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File r13_run_all.ps1 -Exe "F:\...\exe-frozen\tensorlab-XXXXXXXX.exe"
#
# Outputs: <OutDir>\<base>_<Tag>.out.txt / .err.txt  (stdout and stderr captured separately)
# Never writes into the source tree, never calls cargo, never touches tests/ or toolbox/.
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [string]$Tag = 'r13',
    [string]$OutDir = '',
    [int]$TimeoutMs = 60000
)

if ($OutDir -eq '') { $OutDir = $PSScriptRoot }
if (-not (Test-Path $Exe)) { throw "missing exe: $Exe" }
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

# project root derived by walking up 4 levels: r13 -> lastwarn-wire -> review -> docs -> root.
# Needed because .tmp\r12 contains a non-ASCII path segment and this script must stay ASCII-only.
$proj = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
# Root assertion: walking up N levels silently lands on the wrong root if a directory level ever
# changes, which would produce "output exists, but it ran somewhere else" fake evidence.
# The walk must be PROVEN: the derived root has to contain BOTH Cargo.toml and third_party.
if (-not (Test-Path -LiteralPath (Join-Path $proj 'Cargo.toml')) -or -not (Test-Path -LiteralPath (Join-Path $proj 'third_party'))) {
    'ABORT|root_probe_failed|PATH=' + $proj
    exit 2
}
$w1 = Split-Path $PSScriptRoot -Parent
$w3 = $PSScriptRoot
$w2 = Join-Path $proj '.tmp\r12'

$fi = Get-Item $Exe
'EXE|' + $fi.Name + '|' + $fi.Length + ' B|' + (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash + '|' + $fi.LastWriteTime.ToString('yyyy-MM-ddTHH:mm:ss.fffffff')
'TAG|' + $Tag
'OUTDIR|' + $OutDir
'PROJ|' + $proj
'ROOT_OK|Cargo.toml=1|third_party=1|' + $proj
'W1|' + $w1
'W2|' + $w2
'W3|' + $w3

function Invoke-Probe {
    param([string]$Base, [string]$Wd)
    $src = Join-Path $Wd ($Base + '.m')
    if (-not (Test-Path $src)) { 'SKIP|' + $Base + '|MISSING_SCRIPT|' + $src; return }
    $out = Join-Path $OutDir ($Base + '_' + $Tag + '.out.txt')
    $err = Join-Path $OutDir ($Base + '_' + $Tag + '.err.txt')
    $p = Start-Process -FilePath $Exe -ArgumentList @('run', ($Base + '.m'), '--timeout-ms', "$TimeoutMs") -WorkingDirectory $Wd -Wait -PassThru -NoNewWindow -RedirectStandardOutput $out -RedirectStandardError $err
    $ob = 0; $osha = 'ABSENT'
    if (Test-Path $out) { $ob = (Get-Item $out).Length; $osha = (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash }
    $eb = 0; $esha = 'ABSENT'
    if (Test-Path $err) { $eb = (Get-Item $err).Length; $esha = (Get-FileHash -LiteralPath $err -Algorithm SHA256).Hash }
    'PROBE|' + $Base + '|EXIT=' + $p.ExitCode + '|OUT_BYTES=' + $ob + '|OUT_SHA256=' + $osha + '|ERR_BYTES=' + $eb + '|ERR_SHA256=' + $esha
}

# Judge 1/2/3/5/7 sources: gate cells (N1..N4,B1,B2,A1,A2) and semantics probes (P1..P7)
Invoke-Probe -Base 'gate_lastwarn_cells'   -Wd $w1
Invoke-Probe -Base 'tl_lastwarn_semantics' -Wd $w1
Invoke-Probe -Base 'tl_l05'                -Wd $w2
Invoke-Probe -Base 'tl_warn_only'          -Wd $w2
Invoke-Probe -Base 'tl_warn_edge'          -Wd $w2
# Judge 6: report-warnings derived set (raw stderr captured; derivation is done in the report)
Invoke-Probe -Base 'report_warnings_probe' -Wd $w1
# Judge 7: A1/A2 arity errors, identifier + MSGLINE
Invoke-Probe -Base 'L05-A1'                -Wd $w1
Invoke-Probe -Base 'L05-A2'                -Wd $w1
# Three-state cross-run set: A (bare double run) / B (confound) / C (two separate processes)
Invoke-Probe -Base 'tl_crossrun_A'         -Wd $w3
Invoke-Probe -Base 'tl_crossrun_B'         -Wd $w3
Invoke-Probe -Base 'tl_crossrun_C1'        -Wd $w3
Invoke-Probe -Base 'tl_crossrun_C2'        -Wd $w3

'DONE|' + $Tag
