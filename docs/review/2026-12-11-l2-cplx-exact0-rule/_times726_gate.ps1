param([switch]$Capture, [ValidateSet('pre','post')]$Phase = 'pre')
# Single-line byte gate for times.rs :726 — the real-valued multiply `Some(Value::Num(ar * br))`.
# Rationale (Leader 05:17): :726 is the path N5 (NaN*0) / N8 (Inf*0) and F3..F8/F13 depend on.
# :724 is the inline complex four-term product; bundling the two (the old ":713-727 623 B unchanged"
# rule) forbids fixing P7 at all. So the red line is narrowed to: :726 single line byte-identical,
# plus behavioural invariance of N5/N8/F3..F8/F13 (measured separately, not by this script).
$ErrorActionPreference = 'Stop'
$unit = 'F:\软件开发\TensorLab\docs\review\2026-12-11-l2-cplx-exact0-rule'
$times = 'F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\src\builtins\math\elementwise\times.rs'
$base = Join-Path $unit 'times_726_pre.txt'
$lineNo = 726

function LineBytes([string]$path, [int]$n) {
    $bytes = [System.IO.File]::ReadAllBytes($path)
    $start = -1; $count = 0; $i = 0
    while ($i -lt $bytes.Length) {
        if ($start -lt 0) {
            if ($count -eq ($n - 1)) { $start = $i }
        }
        if ($bytes[$i] -eq 10) {
            $count++
            if ($start -ge 0) {
                $len = $i - $start + 1
                $seg = New-Object 'byte[]' $len
                [Array]::Copy($bytes, $start, $seg, 0, $len)
                return , $seg
            }
        }
        $i++
    }
    if ($start -ge 0) {
        $len = $bytes.Length - $start
        $seg = New-Object 'byte[]' $len
        [Array]::Copy($bytes, $start, $seg, 0, $len)
        return , $seg
    }
    return $null
}
function ShaBytes([byte[]]$b) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return (($sha.ComputeHash($b) | ForEach-Object { $_.ToString('x2') }) -join '').ToUpper() } finally { $sha.Dispose() }
}

Write-Output ("PHASE|{0}" -f $Phase)
$whole = [System.IO.File]::ReadAllBytes($times)
$wcr = 0; $wlf = 0; foreach ($x in $whole) { if ($x -eq 13) { $wcr++ }; if ($x -eq 10) { $wlf++ } }
Write-Output ("WHOLE_FILE|BYTES={0}|LF={1}|CR={2}|SHA={3}" -f $whole.Length, $wlf, $wcr, (Get-FileHash $times -Algorithm SHA256).Hash)

$cur = LineBytes $times $lineNo
if ($null -eq $cur) { Write-Output 'ABORT|line_726_not_found'; exit 2 }
Write-Output ("LINE_{0}|BYTES={1}|SHA={2}|TEXT=[{3}]" -f $lineNo, $cur.Length, (ShaBytes $cur), ([System.Text.Encoding]::UTF8.GetString($cur).TrimEnd("`n")))

if ($Capture) {
    if ($Phase -ne 'pre') { Write-Output 'ABORT|capture_only_in_pre'; exit 2 }
    [System.IO.File]::WriteAllBytes($base, $cur)
    Write-Output ("CAPTURED|{0}|BYTES={1}|SHA={2}" -f (Split-Path $base -Leaf), $cur.Length, (ShaBytes $cur))
    Write-Output 'GATE_VERDICT=BASELINE_WRITTEN'
    exit 0
}

if (-not (Test-Path $base)) { Write-Output 'ABORT|baseline_missing (run -Capture -Phase pre first)'; exit 2 }
$ref = [System.IO.File]::ReadAllBytes($base)
$same = ($ref.Length -eq $cur.Length)
if ($same) { for ($i = 0; $i -lt $ref.Length; $i++) { if ($ref[$i] -ne $cur[$i]) { $same = $false; break } } }
Write-Output ("BASELINE|{0}|BYTES={1}|SHA={2}" -f (Split-Path $base -Leaf), $ref.Length, (ShaBytes $ref))
Write-Output ("BYTE_IDENTICAL_TO_PRE={0}" -f $same)
if (-not $same) { Write-Output ("FIRST_DIFF_AT_BYTE={0}" -f $(for ($i = 0; $i -lt [Math]::Min($ref.Length, $cur.Length); $i++) { if ($ref[$i] -ne $cur[$i]) { $i; break } })); Write-Output 'GATE_VERDICT=FAIL'; exit 1 }
Write-Output 'GATE_VERDICT=OK'
exit 0
