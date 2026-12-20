# repro-97-backtick-cr.ps1 -- minimal reproduction for pit 97 (PowerShell backtick escape -> CR).
# Claim: inside a DOUBLE-QUOTED PowerShell string, backtick + "r" is an escape sequence that
# yields CR (0x0D). It is silent: no warning, no error, exit code 0, and the value still
# "looks" right. Detection that actually catches it: COUNT CR (0x0D). Do not read the value.
# This file intentionally keeps the bad form (line marked BAD) next to two safe forms.
$bad    = "same as `reset does"    # BAD: the backtick-r pair became CR before the word "eset"
$safe1  = 'same as reset does'     # single quotes: no escape processing
$safe2  = ('same as ' + [char]114 + 'eset does')   # explicit char, no backtick involved

'BAD_LEN=' + $bad.Length
'SAFE1_LEN=' + $safe1.Length
'SAFE2_LEN=' + $safe2.Length

$crBad = 0
foreach ($ch in $bad.ToCharArray()) { if ([int]$ch -eq 13) { $crBad++ } }
'BAD_CR_COUNT=' + $crBad
'BAD_CODES=' + (($bad.ToCharArray() | ForEach-Object { [int]$_ }) -join ',')

# Reading the value cannot tell them apart except by length/char codes:
'LOOKS_EQUAL_AFTER_STRIPPING_CR=' + ($bad.Replace([string][char]13, '') -eq $safe1)

# Byte-level evidence: write both forms out and count LF/CR on disk.
$pBad  = Join-Path $PSScriptRoot 'repro-97-bad.txt'
$pSafe = Join-Path $PSScriptRoot 'repro-97-safe.txt'
[System.IO.File]::WriteAllText($pBad,  $bad,   (New-Object System.Text.UTF8Encoding($false)))
[System.IO.File]::WriteAllText($pSafe, $safe1, (New-Object System.Text.UTF8Encoding($false)))
foreach ($pair in @(@('BAD', $pBad), @('SAFE', $pSafe))) {
    $b = [System.IO.File]::ReadAllBytes($pair[1])
    $lf = 0; $cr = 0
    foreach ($x in $b) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
    '{0}_FILE|BYTES={1}|LF={2}|CR={3}|SHA={4}' -f $pair[0], $b.Length, $lf, $cr, (Get-FileHash $pair[1] -Algorithm SHA256).Hash
}
'VERDICT=every statement above is silent; only the CR count and the byte length differ.'
