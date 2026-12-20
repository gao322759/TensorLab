# ASCII-only. TEXT-anchored byte gate for the pure-real multiply line in times.rs
# (`Some(Value::Num(ar * br))`). Supersedes the old line-number-anchored gate: nothing below
# selects a line by its number.
#
# Criterion = the baseline LINE BYTES (_times_gate_text.anchor_pre.bin). The gate splits times.rs
# into lines, byte-compares EVERY line against the baseline bytes, and requires exactly one hit.
# The baseline line number is recorded data (_times_gate_text.anchor_pre.lineno.txt, captured
# before the change); it is read ONLY to report the displacement (current hit line - baseline
# line), never to pick the line. Re-baselining = rewriting the two data files, not editing code.
#
# Exit 0 = OK, 1 = FAIL (hit count != 1 or bytes differ), 2 = baseline data missing.
param([ValidateSet('pre', 'post')][string]$Phase = 'post')
$ErrorActionPreference = 'Stop'
$unit = $PSScriptRoot
$repo = Split-Path (Split-Path (Split-Path $unit -Parent) -Parent) -Parent
$times = Join-Path $repo 'third_party\runmat\runmat-runtime\src\builtins\math\elementwise\times.rs'
$baseBytes = Join-Path $unit '_times_gate_text.anchor_pre.bin'
$baseLineFile = Join-Path $unit '_times_gate_text.anchor_pre.lineno.txt'

function SplitLines([byte[]]$b) {
    $lines = New-Object System.Collections.Generic.List[byte[]]
    $start = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($b[$i] -eq 10) {
            $len = $i - $start + 1
            $seg = New-Object 'byte[]' $len
            [Array]::Copy($b, $start, $seg, 0, $len)
            $lines.Add($seg)
            $start = $i + 1
        }
    }
    if ($start -lt $b.Length) {
        $len = $b.Length - $start
        $seg = New-Object 'byte[]' $len
        [Array]::Copy($b, $start, $seg, 0, $len)
        $lines.Add($seg)
    }
    return , $lines
}
function ShaBytes([byte[]]$b) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ((-join ($sha.ComputeHash($b) | ForEach-Object { $_.ToString('x2') })).ToUpper()) } finally { $sha.Dispose() }
}
function Same([byte[]]$x, [byte[]]$y) {
    if ($x.Length -ne $y.Length) { return $false }
    for ($k = 0; $k -lt $x.Length; $k++) { if ($x[$k] -ne $y[$k]) { return $false } }
    return $true
}
function CountByte([byte[]]$b, [byte]$v) {
    $c = 0
    foreach ($x in $b) { if ($x -eq $v) { $c++ } }
    return $c
}
function LineText([byte[]]$b) {
    return ([System.Text.Encoding]::UTF8.GetString($b)).TrimEnd("`n").TrimEnd("`r")
}

Write-Output ("PHASE|{0}" -f $Phase)
$whole = [System.IO.File]::ReadAllBytes($times)
Write-Output ("WHOLE_FILE|BYTES={0}|LF={1}|CR={2}|SHA={3}" -f $whole.Length, (CountByte $whole 10), (CountByte $whole 13), (ShaBytes $whole))

if (-not (Test-Path $baseBytes)) { Write-Output 'ABORT|anchor_pre_bytes_missing'; exit 2 }
if (-not (Test-Path $baseLineFile)) { Write-Output 'ABORT|anchor_pre_lineno_missing'; exit 2 }
$ref = [System.IO.File]::ReadAllBytes($baseBytes)
$baseLine = [int]([System.IO.File]::ReadAllText($baseLineFile).Trim())
Write-Output ("ANCHOR_BASELINE|BYTES={0}|LF={1}|CR={2}|SHA={3}|TEXT=[{4}]" -f $ref.Length, (CountByte $ref 10), (CountByte $ref 13), (ShaBytes $ref), (LineText $ref))

$lines = SplitLines $whole
Write-Output ("LINES_SCANNED={0}" -f $lines.Count)

# IndexOf: byte-line scan over the whole file; hit = 1-based line index of every byte-identical line.
$hits = New-Object System.Collections.Generic.List[int]
for ($i = 0; $i -lt $lines.Count; $i++) {
    if (Same $lines[$i] $ref) { $hits.Add($i + 1) }
}
$expectN = 1
$actualN = $hits.Count
Write-Output ("ANCHOR_SCAN|EXPECT_N={0}|ACTUAL_N={1}|HIT_LINES={2}" -f $expectN, $actualN, ($hits -join ','))
if ($actualN -ne $expectN) { Write-Output 'GATE_VERDICT=FAIL|REASON=anchor_line_count_mismatch'; exit 1 }

$hitLine = $hits[0]
$cur = $lines[$hitLine - 1]
$sameBytes = Same $cur $ref
$shift = $hitLine - $baseLine
$shiftStr = '' + $shift
if ($shift -ge 0) { $shiftStr = '+' + $shift }

Write-Output ("INDEXOF_HIT|LINE={0}|BYTES={1}|LF={2}|CR={3}|SHA={4}|TEXT=[{5}]" -f $hitLine, $cur.Length, (CountByte $cur 10), (CountByte $cur 13), (ShaBytes $cur), (LineText $cur))
Write-Output ("DISPLACEMENT|BASELINE_LINE={0}|CURRENT_LINE={1}|SHIFT={2}" -f $baseLine, $hitLine, $shiftStr)
Write-Output ("SAME_CHECK|Same()={0}|BYTES={1}|SHA={2}" -f $sameBytes, $cur.Length, (ShaBytes $cur))

if (-not $sameBytes) { Write-Output 'GATE_VERDICT=FAIL|REASON=bytes_differ'; exit 1 }
Write-Output 'GATE_VERDICT=OK'
exit 0
