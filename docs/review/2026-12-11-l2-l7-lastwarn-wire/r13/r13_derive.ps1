# r13_derive.ps1 -- derive the report-warnings artifact from the r13 stderr using EXACTLY the same
# rule as the r12 baseline, then compare sha; and compute the A1/A2 MSGLINE sha from the first line.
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
$derivedPath = Join-Path $PSScriptRoot 'report-warnings-derived-r13.txt'
$bytes = [Text.Encoding]::ASCII.GetBytes($sb.ToString())
[IO.File]::WriteAllBytes($derivedPath, $bytes)
'DERIVED|BYTES=' + $bytes.Length + '|SHA256=' + (Get-FileHash -LiteralPath $derivedPath -Algorithm SHA256).Hash + '|COUNT=' + $w.Count
'BASELINE|BYTES=127|SHA256=221EF58B5545DE38681C9B1F98C6E32D5D0730BC93444CF076C9CCEBB1ADCA41'
foreach ($l in $w) { '  CELLTEXT|' + $l }

foreach ($t in @('L05-A1', 'L05-A2')) {
    $p = Join-Path $PSScriptRoot ($t + '_r13.err.txt')
    if (-not (Test-Path $p)) { 'MSGLINE|' + $t + '|ABSENT'; continue }
    $raw = [IO.File]::ReadAllText($p)
    $first = ($raw -split "`r`n")[0]
    $b = [Text.Encoding]::ASCII.GetBytes($first)
    $alg = [System.Security.Cryptography.SHA256]::Create()
    $h = $alg.ComputeHash($b)
    $hex = ($h | ForEach-Object { $_.ToString('x2') }) -join ''
    'MSGLINE|' + $t + '|BYTES=' + $b.Length + '|SHA256=' + $hex + '|TEXT=[' + $first + ']'
}
'EXPECT|A1|SHA256=8e482484cf4a6aa67e91bb29f9eb0f0d9b1a14680fe0e30a9a4e4c86a577302f'
'EXPECT|A2|SHA256=9a2022bec7d54b9a970d5537148248f83a65953945b4ec8ddf9ee012b18a1f99'
