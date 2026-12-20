# ASCII-only. RED LINE gate (read-only): proves third_party\...\elementwise\times.rs:713-727 is
# untouched, and reports the tree status of the two paths this task may ever touch.
# Writes NOTHING. Exit 1 on violation.
#
#   -Phase pre   : expects segment 623 B / AD8D0B3D... and times.rs+diagnostics status = 0 lines (clean)
#   -Phase post  : expects segment 623 B / AD8D0B3D... and diagnostics status = 0; times.rs may be modified
#
# Run this BOTH before and after any in-tree change, same script, same batch of output.
param([ValidateSet('pre', 'post')][string]$Phase = 'pre')
$ErrorActionPreference = 'Stop'
$unit = $PSScriptRoot
$repo = Split-Path (Split-Path (Split-Path $unit -Parent) -Parent) -Parent

$timesRs = Join-Path $repo 'third_party\runmat\runmat-runtime\src\builtins\math\elementwise\times.rs'
$diagDir = Join-Path $repo 'third_party\runmat\runmat-runtime\src\builtins\diagnostics'
$segPre = Join-Path $unit 'times_713_727_pre.txt'
$git = 'C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe'

$SEG_BYTES = 623
$SEG_SHA = 'AD8D0B3DA06AD47E86A96A718E6396B3F895E164230DDFE3290C5BBB112E8FA7'

$fail = New-Object System.Collections.Generic.List[string]
function Check([string]$name, $expect, $actual) {
    $ok = ($expect -eq $actual)
    Write-Output ("{0}|EXPECT={1}|ACTUAL={2}|ASSERT={3}" -f $name, $expect, $actual, $ok)
    if (-not $ok) { $fail.Add($name) }
}

$b = [System.IO.File]::ReadAllBytes($timesRs)
$txt = [System.Text.Encoding]::UTF8.GetString($b)
$wholeSha = (Get-FileHash $timesRs -Algorithm SHA256).Hash
Write-Output ("WHOLE_FILE|PHASE={0}|BYTES={1}|LF={2}|CR={3}|SHA={4}" -f $Phase, $b.Length, ([regex]::Matches($txt, "`n")).Count, ([regex]::Matches($txt, "`r")).Count, $wholeSha)

$starts = New-Object System.Collections.Generic.List[int]
$starts.Add(0)
for ($i = 0; $i -lt $b.Length; $i++) { if ($b[$i] -eq 10) { $starts.Add($i + 1) } }
Write-Output ("LINE_COUNT={0}" -f ($starts.Count - 1))
$s = $starts[712]; $e = $starts[727]
$len = $e - $s
$seg = New-Object byte[] $len
[Array]::Copy($b, $s, $seg, 0, $len)
$segSha = (Get-FileHash -InputStream (New-Object System.IO.MemoryStream(, $seg)) -Algorithm SHA256).Hash
$segTxt = [System.Text.Encoding]::UTF8.GetString($seg)
Write-Output ("SEG_713_727|PHASE={0}|BYTES={1}|LF={2}|CR={3}|SHA={4}" -f $Phase, $len, ([regex]::Matches($segTxt, "`n")).Count, ([regex]::Matches($segTxt, "`r")).Count, $segSha)

Check 'SEG_BYTES' $SEG_BYTES $len
Check 'SEG_SHA' $SEG_SHA $segSha

if (Test-Path $segPre) {
    $pre = [System.IO.File]::ReadAllBytes($segPre)
    $same = ($pre.Length -eq $seg.Length)
    if ($same) { for ($k = 0; $k -lt $seg.Length; $k++) { if ($seg[$k] -ne $pre[$k]) { $same = $false; break } } }
    Write-Output ("SEG_VS_PRE_FILE|PRE_BYTES={0}|BYTE_IDENTICAL={1}" -f $pre.Length, $same)
    Check 'SEG_BYTE_IDENTICAL_TO_PRE' $true $same
}
else {
    Write-Output ("SEG_VS_PRE_FILE|MISSING={0}" -f $segPre)
    $fail.Add('SEG_PRE_MISSING')
}

$stTimes = @(& $git -C $repo status --porcelain -- 'third_party/runmat/runmat-runtime/src/builtins/math/elementwise/times.rs')
$stDiag = @(& $git -C $repo status --porcelain -- 'third_party/runmat/runmat-runtime/src/builtins/diagnostics')
$nTimes = ($stTimes | Where-Object { $_.Trim().Length -gt 0 }).Count
$nDiag = ($stDiag | Where-Object { $_.Trim().Length -gt 0 }).Count
Write-Output ("TREE_STATUS|PHASE={0}|TIMES_RS_LINES={1}|DIAGNOSTICS_LINES={2}" -f $Phase, $nTimes, $nDiag)

Check 'DIAGNOSTICS_CLEAN' 0 $nDiag
if ($Phase -eq 'pre') { Check 'TIMES_RS_CLEAN_PRE' 0 $nTimes }
else { Write-Output ("TIMES_RS_POST_LINES={0}|EXPECTED_NONZERO_AFTER_APPLY" -f $nTimes) }

Write-Output ("PROBE_ANCHOR_STILL_ABSENT_CHECK|NOTE=see task, not asserted here")
if ($fail.Count -gt 0) {
    Write-Output ("REDLINE_VERDICT=VIOLATION|FAILED={0}" -f ($fail -join ','))
    exit 1
}
Write-Output ("REDLINE_VERDICT=OK|PHASE={0}" -f $Phase)
exit 0
