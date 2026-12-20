# ASCII-only. HISTORICAL: the exact script that produced push_unchanged_check.txt.
# It only works against the PRE-change warning.rs (58,181 B / 79FE7DBA…6D0AD0) because it
# asserts fixed line numbers 487 / 496 / 500. Do NOT run it against the post-change file.
# The position-independent replacement is _push_check.ps1.
$unit = $PSScriptRoot
$f = Join-Path $unit '..\..\..\third_party\runmat\runmat-runtime\src\builtins\diagnostics\warning.rs'
$f = [System.IO.Path]::GetFullPath($f)
$lines = [System.IO.File]::ReadAllLines($f)

'FILE=' + $f
'BYTES=' + (Get-Item $f).Length
'SHA=' + (Get-FileHash -Path $f -Algorithm SHA256).Hash
''

$push = @()
for ($i = 0; $i -lt $lines.Length; $i++) { if ($lines[$i] -match 'warning_store::push') { $push += ($i + 1) } }
'PUSH_LINES=' + ($push -join ',')

$rec = @()
for ($i = 0; $i -lt $lines.Length; $i++) { if ($lines[$i] -match 'mgr\.record_last\(') { $rec += ($i + 1) } }
'RECORD_CALL_LINES=' + ($rec -join ',')

$guardLo = 484
$guardHi = 490

$okPush = ($push.Count -eq 2) -and ($push -contains 496) -and ($push -contains 500)
$okRec = ($rec.Count -eq 1) -and ($rec -contains 487)
$okOutside = $true
foreach ($p in $push) { if (($p -ge $guardLo) -and ($p -le $guardHi)) { $okOutside = $false } }
$okGuardLine = ($lines[485] -match 'matches!\(action, WarningAction::Display \| WarningAction::AsError\)')
$okSuppress = ($lines[492] -match 'WarningAction::Suppress => Ok\(Value::Num\(0\.0\)\)')
$okDisplayPush = ($lines[495] -match 'print_warning\(') -and ($lines[495].Length -ge 0)
$okDisplayArm = ($lines[493] -match 'WarningAction::Display =>')
$okAsErrorArm = ($lines[498] -match 'WarningAction::AsError =>')

'CHECK_1_PUSH_AT_496_500=' + $(if ($okPush) { 'PASS' } else { 'FAIL' })
'CHECK_2_RECORD_CALL_AT_487=' + $(if ($okRec) { 'PASS' } else { 'FAIL' })
'CHECK_3_PUSH_OUTSIDE_GUARD_484_490=' + $(if ($okOutside) { 'PASS' } else { 'FAIL' })
'CHECK_4_GUARD_LINE_486_EXACT=' + $(if ($okGuardLine) { 'PASS' } else { 'FAIL' })
'CHECK_5_SUPPRESS_ARM_493_EXACT=' + $(if ($okSuppress) { 'PASS' } else { 'FAIL' })
'CHECK_6_DISPLAY_ARM_494=' + $(if ($okDisplayArm) { 'PASS' } else { 'FAIL' })
'CHECK_7_ASERROR_ARM_499=' + $(if ($okAsErrorArm) { 'PASS' } else { 'FAIL' })

$all = $okPush -and $okRec -and $okOutside -and $okGuardLine -and $okSuppress -and $okDisplayArm -and $okAsErrorArm
'OVERALL=' + $(if ($all) { 'PASS' } else { 'FAIL' })
''
'---- verbatim 484..510 ----'
for ($i = 483; $i -le 509; $i++) { ('{0,4}| {1}' -f ($i + 1), $lines[$i]) }
'---- end ----'
