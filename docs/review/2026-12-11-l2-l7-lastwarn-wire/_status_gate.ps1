# ASCII-only. Change-set gate: after landing, the ONLY new entries under third_party/runmat
# must be the three files I touched. Compares a before-capture against a fresh after-capture.
# FAIL if anything else appeared or disappeared (40 pre-existing M lines are other people's work).
param([string]$Before = 'status-before-20261211-0341.txt')
$unit = $PSScriptRoot
$git = 'C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe'
$repo = Split-Path (Split-Path (Split-Path $unit -Parent) -Parent) -Parent
$beforePath = Join-Path $unit $Before
if (-not (Test-Path -LiteralPath $beforePath)) { 'ABORT=missing_before_' + $Before; exit 2 }

$before = @([System.IO.File]::ReadAllLines($beforePath) | Where-Object { $_ -ne '' })
$after = @(& $git -C $repo status --porcelain -- third_party/runmat | Where-Object { $_ -ne '' })

'BEFORE_COUNT=' + $before.Count
'AFTER_COUNT=' + $after.Count

$added = @($after | Where-Object { $before -notcontains $_ })
$removed = @($before | Where-Object { $after -notcontains $_ })

'ADDED_COUNT=' + $added.Count
$added | ForEach-Object { 'ADDED|' + $_ }
'REMOVED_COUNT=' + $removed.Count
$removed | ForEach-Object { 'REMOVED|' + $_ }

$wantWarning = @($added | Where-Object { $_ -match 'runmat-runtime/src/builtins/diagnostics/warning\.rs$' })
$wantMod     = @($added | Where-Object { $_ -match 'runmat-runtime/src/builtins/diagnostics/mod\.rs$' })
$wantNew     = @($added | Where-Object { $_ -match 'runmat-runtime/src/builtins/diagnostics/lastwarn\.rs$' })

'CHECK_1_ADDED_IS_3=' + $(if ($added.Count -eq 3) { 'PASS' } else { 'FAIL' })
'CHECK_2_NO_REMOVED=' + $(if ($removed.Count -eq 0) { 'PASS' } else { 'FAIL' })
'CHECK_3_WARNING_M=' + $(if (($wantWarning.Count -eq 1) -and ($wantWarning[0] -match '^ M ')) { 'PASS' } else { 'FAIL' })
'CHECK_4_MOD_M=' + $(if (($wantMod.Count -eq 1) -and ($wantMod[0] -match '^ M ')) { 'PASS' } else { 'FAIL' })
'CHECK_5_LASTWARN_UNTRACKED=' + $(if (($wantNew.Count -eq 1) -and ($wantNew[0] -match '^\?\? ')) { 'PASS' } else { 'FAIL' })
$all = ($added.Count -eq 3) -and ($removed.Count -eq 0) -and ($wantWarning.Count -eq 1) -and ($wantMod.Count -eq 1) -and ($wantNew.Count -eq 1)
'OVERALL=' + $(if ($all) { 'PASS' } else { 'FAIL' })
