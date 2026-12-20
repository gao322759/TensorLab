# ASCII-only. Machine check (position independent): observable-output statements (print / push)
# live OUTSIDE the last_warning record guard, and warning_store::push stays only in the
# Display / AsError arms. Works for both pre- and post-change versions of warning.rs.
# NOTE: the pre-change run of this check used fixed line numbers (see push_unchanged_check.txt);
# this version locates the guard by its text so it survives line shifts.
$unit = $PSScriptRoot
$p1 = Split-Path $unit -Parent
$p2 = Split-Path $p1 -Parent
$repo = Split-Path $p2 -Parent
$f = Join-Path $repo 'third_party\runmat\runmat-runtime\src\builtins\diagnostics\warning.rs'
$lines = [System.IO.File]::ReadAllLines($f)

'FILE=' + $f
'BYTES=' + (Get-Item $f).Length
'SHA=' + (Get-FileHash -Path $f -Algorithm SHA256).Hash
''

$guard = @()
for ($i = 0; $i -lt $lines.Length; $i++) { if ($lines[$i] -match 'matches!\(action, WarningAction::Display \| WarningAction::') { $guard += ($i + 1) } }
'GUARD_LINES=' + ($guard -join ',')
'GUARD_TEXT=' + $(if ($guard.Count -ge 1) { $lines[$guard[0] - 1].Trim() } else { '<none>' })

$push = @()
for ($i = 0; $i -lt $lines.Length; $i++) { if ($lines[$i] -match 'warning_store::push') { $push += ($i + 1) } }
'PUSH_LINES=' + ($push -join ',')

$rec = @()
for ($i = 0; $i -lt $lines.Length; $i++) { if ($lines[$i] -match 'mgr\.record_last\(') { $rec += ($i + 1) } }
'RECORD_CALL_LINES=' + ($rec -join ',')

$print = @()
for ($i = 0; $i -lt $lines.Length; $i++) { if ($lines[$i] -match 'print_warning\(&identifier') { $print += ($i + 1) } }
'PRINT_WARNING_LINES=' + ($print -join ',')

$g = if ($guard.Count -ge 1) { $guard[0] } else { -1 }
$okGuardCount = ($guard.Count -eq 1)
$okRecordInGuard = ($rec.Count -eq 1) -and ($g -gt 0) -and ($rec[0] -ge $g) -and ($rec[0] -le ($g + 3))
$okPushCount = ($push.Count -eq 2)
$okPushAfterGuard = $true
foreach ($p in $push) { if ($p -le $g) { $okPushAfterGuard = $false } }
$okPrintAfterGuard = $true
foreach ($p in $print) { if ($p -le $g) { $okPrintAfterGuard = $false } }
$okDisplayArm = $false
$okAsErrorArm = $false
for ($i = $g; $i -lt [Math]::Min($g + 20, $lines.Length); $i++) {
    if ($lines[$i] -match 'WarningAction::Display =>') { $okDisplayArm = $true }
    if ($lines[$i] -match 'WarningAction::AsError =>') { $okAsErrorArm = $true }
}

'CHECK_1_SINGLE_GUARD=' + $(if ($okGuardCount) { 'PASS' } else { 'FAIL' })
'CHECK_2_RECORD_CALL_INSIDE_GUARD=' + $(if ($okRecordInGuard) { 'PASS' } else { 'FAIL' })
'CHECK_3_PUSH_COUNT_2=' + $(if ($okPushCount) { 'PASS' } else { 'FAIL' })
'CHECK_4_PUSH_AFTER_GUARD=' + $(if ($okPushAfterGuard) { 'PASS' } else { 'FAIL' })
'CHECK_5_PRINT_WARNING_AFTER_GUARD=' + $(if ($okPrintAfterGuard) { 'PASS' } else { 'FAIL' })
'CHECK_6_DISPLAY_ARM_PRESENT=' + $(if ($okDisplayArm) { 'PASS' } else { 'FAIL' })
'CHECK_7_ASERROR_ARM_PRESENT=' + $(if ($okAsErrorArm) { 'PASS' } else { 'FAIL' })

$all = $okGuardCount -and $okRecordInGuard -and $okPushCount -and $okPushAfterGuard -and $okPrintAfterGuard -and $okDisplayArm -and $okAsErrorArm
'OVERALL=' + $(if ($all) { 'PASS' } else { 'FAIL' })
''
'---- verbatim around guard (line ' + $g + ') ----'
for ($i = [Math]::Max(0, $g - 4); $i -le [Math]::Min($lines.Length - 1, $g + 26); $i++) { ('{0,4}| {1}' -f ($i + 1), $lines[$i]) }
'---- end ----'
