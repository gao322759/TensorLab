# r13_derive2.ps1 -- FIXED version of r13_derive.ps1.
# Defect in v1: it split on CRLF ("`r`n") while these stderr captures are LF-only, so the whole
# file landed in line 1 and the "message line" sha degenerated to the whole-file sha
# (afc7bc3a... = the L05-A1 ERR_SHA256). Recorded, not deleted.
# v1 is kept on disk as evidence; this v2 splits on LF and strips a trailing CR defensively.
# The derived artifact is written under a NEW name so v1's output is not overwritten.
# ASCII-only script.
$err = Join-Path $PSScriptRoot 'report_warnings_probe_r13.err.txt'
$lines = @(Get-Content -LiteralPath $err)
$w = @()
foreach ($l in $lines) {
    if ($l.StartsWith('Warning: ')) { $w += $l.Substring(9) }
}

$sb = New-Object System.Text.StringBuilder
[void]$sb.Append("KIND|report-warnings-set`r`n")
[void]$sb.Append("SOURCE|stderr lines matching ^Warning: `r`n")
[void]$sb.Append("COUNT|" + $w.Count + "`r`n")
for ($i = 0; $i -lt $w.Count; $i++) {
    [void]$sb.Append("CELL|" + ($i + 1) + "|" + $w[$i] + "`r`n")
}
$derivedPath = Join-Path $PSScriptRoot 'report-warnings-derived-r13b.txt'
$bytes = [Text.Encoding]::ASCII.GetBytes($sb.ToString())
[IO.File]::WriteAllBytes($derivedPath, $bytes)
'DERIVED_B|BYTES=' + $bytes.Length + '|SHA256=' + (Get-FileHash -LiteralPath $derivedPath -Algorithm SHA256).Hash + '|COUNT=' + $w.Count
'BASELINE_B|BYTES=127|SHA256=221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41'
foreach ($l in $w) { '  CELLTEXT|' + $l }

foreach ($t in @('L05-A1', 'L05-A2')) {
    $p = Join-Path $PSScriptRoot ($t + '_r13.err.txt')
    if (-not (Test-Path $p)) { 'MSGLINE2|' + $t + '|ABSENT'; continue }
    $raw = [IO.File]::ReadAllText($p)
    $arr = $raw -split "`n"
    $first = $arr[0]
    if ($first.EndsWith("`r")) { $first = $first.Substring(0, $first.Length - 1) }
    $b = [Text.Encoding]::ASCII.GetBytes($first)
    $alg = [System.Security.Cryptography.SHA256]::Create()
    $h = $alg.ComputeHash($b)
    $hex = ($h | ForEach-Object { $_.ToString('x2') }) -join ''
    'MSGLINE2|' + $t + '|BYTES=' + $b.Length + '|SHA256=' + $hex + '|TEXT=[' + $first + ']|LINE_COUNT=' + $arr.Count
}
'EXPECT2|A1|BYTES=51|SHA256=8e482484cf4a6aa67e91bb29f9eb0f0d9b1a14680fe0e30a9a4e4c86a577302f'
'EXPECT2|A2|BYTES=50|SHA256=9a2022bec7d54b9a970d5537148248f83a65953945b4ec8ddf9ee012b18a1f99'
