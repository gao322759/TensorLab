# Base pre-check for every gate / comparison run (FINAL-REGATE hard prerequisite).
# ASCII only: PS 5.1 reads .ps1 as ANSI, and the repo path below is passed in as a parameter,
# never embedded here.
#
# Why this exists: mount_toolbox() resolves ONE directory (toolbox_dir()) and recurses only its
# sub-directories (lib.rs:84-110, candidates at :477-540). Three independent ways make an exe read
# a NON-repo toolbox\:
#   (1) launching an exe that lives under dist\...\ or frozen\v0.2.0\  (sibling toolbox\ copy)
#   (2) cwd falling inside dist\...\ or frozen\v0.2.0\           (sibling toolbox\ copy)
#   (3) env var TL_TOOLBOX_DIR pointing anywhere
# Any of them => the SAME exe executes DIFFERENT function implementations. A gate that passes in
# that state is not evidence about the repo tree.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File precheck_base.ps1 `
#       -Repo F:\path\to\TensorLab `
#       -Exe  F:\path\to\TensorLab\target\debug\tensorlab.exe
#
# Exit code: 0 = all PASS, 1 = at least one FAIL. Every line is printed as:
#   PRECHECK <item>=<PASS|FAIL> | observed=<...> | expected=<...>

param(
    [Parameter(Mandatory=$true)][string]$Repo,
    [Parameter(Mandatory=$true)][string]$Exe
)

$ErrorActionPreference = 'Continue'
$fail = 0
$lines = New-Object System.Collections.Generic.List[string]

function Report([string]$item, [bool]$ok, [string]$observed, [string]$expected) {
    $verdict = 'FAIL'
    if ($ok) { $verdict = 'PASS' }
    $lines.Add('PRECHECK ' + $item + '=' + $verdict + ' | observed=' + $observed + ' | expected=' + $expected)
}

# --- 1. TL_TOOLBOX_DIR must be unset -----------------------------------------
$ttd = [Environment]::GetEnvironmentVariable('TL_TOOLBOX_DIR')
$ttdOk = [string]::IsNullOrEmpty($ttd)
$ttdObs = '<unset>'
if (-not $ttdOk) { $ttdObs = '<' + $ttd + '>' }
Report 'TL_TOOLBOX_DIR_UNSET' $ttdOk $ttdObs '<unset>'

# --- 2. cwd must be the repo root -------------------------------------------
$cwd = (Get-Location).Path
$repoFull = [System.IO.Path]::GetFullPath($Repo).TrimEnd('\')
$cwdFull = [System.IO.Path]::GetFullPath($cwd).TrimEnd('\')
$cwdOk = [string]::Equals($cwdFull, $repoFull, [System.StringComparison]::OrdinalIgnoreCase)
Report 'CWD_IS_REPO_ROOT' $cwdOk $cwdFull $repoFull

# --- 3. exe must live under target\artifacts or target\debug, not dist\frozen --
$exeOk = $false
$exeObs = '<missing>'
$exeExpect = $repoFull + '\target\{artifacts|debug}\*.exe'
if (-not (Test-Path -LiteralPath $Exe)) {
    $exeObs = '<not found: ' + $Exe + '>'
} else {
    $exeFull = [System.IO.Path]::GetFullPath($Exe)
    $exeObs = $exeFull
    $inTarget = $false
    if ($exeFull.StartsWith($repoFull + '\target\artifacts\', [System.StringComparison]::OrdinalIgnoreCase)) { $inTarget = $true }
    if ($exeFull.StartsWith($repoFull + '\target\debug\',     [System.StringComparison]::OrdinalIgnoreCase)) { $inTarget = $true }
    $inBadTree = $false
    if ($exeFull.IndexOf('\dist\',   [System.StringComparison]::OrdinalIgnoreCase) -ge 0) { $inBadTree = $true }
    if ($exeFull.IndexOf('\frozen\', [System.StringComparison]::OrdinalIgnoreCase) -ge 0) { $inBadTree = $true }
    $exeOk = ($inTarget -and (-not $inBadTree))
}
Report 'EXE_UNDER_TARGET' $exeOk $exeObs $exeExpect

# --- 4. build window must be closed (informational, still FAIL on conflict) ---
$alive = Get-Process cargo,rustc,link -ErrorAction SilentlyContinue
$aliveOk = ($null -eq $alive)
$aliveObs = '<none>'
if (-not $aliveOk) {
    $aliveObs = (($alive | ForEach-Object { $_.ProcessName + ':' + $_.Id }) -join ',')
}
Report 'NO_BUILD_PROCESS' $aliveOk $aliveObs '<none>'

foreach ($l in $lines) {
    if ($l.IndexOf('=FAIL', [System.StringComparison]::Ordinal) -ge 0) { $fail = 1 }
    $l
}
'PRECHECK_VERDICT=' + $(if ($fail -eq 0) { 'PASS' } else { 'FAIL' })
exit $fail
