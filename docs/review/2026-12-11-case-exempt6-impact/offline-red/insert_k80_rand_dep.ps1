# insert_k80_rand_dep.ps1  (ASCII only)
# Inserts one bullet right after the K80 "R20/R21" discipline line (EXPECT_MATCHES must be 1).
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$gaps = Join-Path $root 'docs\gaps.md'
$frag = Join-Path $PSScriptRoot '_k80-rand-dep.md'
$snap = Join-Path $PSScriptRoot '_gaps.md.PRE4'

function Sha([byte[]]$b) { return ([Security.Cryptography.SHA256]::Create().ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join '' }
function Report([byte[]]$b, [string]$tag) {
  $lf = 0; $cr = 0; $bare = 0
  for ($i = 0; $i -lt $b.Length; $i++) {
    if ($b[$i] -eq 0x0A) { $lf++; if ($i -eq 0 -or $b[$i - 1] -ne 0x0D) { $bare++ } }
    elseif ($b[$i] -eq 0x0D) { $cr++ }
  }
  $h = Sha $b
  Write-Host ('{0}: BYTES={1} SHA256={2} LF={3} CR={4} BARE_LF={5} BOM={6} PREFIX8={7} SUFFIX8={8}' -f $tag, $b.Length, $h, $lf, $cr, $bare, ($b.Length -ge 3 -and $b[0] -eq 0xEF), $h.Substring(0, 8), $h.Substring(56))
}
function Same([byte[]]$a, [byte[]]$b) {
  if ($a.Length -ne $b.Length) { return $false }
  for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { return $false } }
  return $true
}

$pre = [IO.File]::ReadAllBytes($gaps)
Report $pre 'PRE'
[IO.File]::WriteAllBytes($snap, $pre)

$text = [IO.File]::ReadAllText($gaps, [Text.Encoding]::UTF8)
$lines = $text -split "`r`n"
$hits = @()
for ($i = 0; $i -lt $lines.Length; $i++) {
  if ($lines[$i] -match '\*\*R20\*\*' -and $lines[$i] -match '\*\*R21\*\*') { $hits += $i }
}
'EXPECT_MATCHES=1'
'ACTUAL_MATCHES={0}' -f $hits.Count
if ($hits.Count -ne 1) { throw 'ANCHOR_MATCH_COUNT_MISMATCH_ABORT' }
$idx = $hits[0]
'ANCHOR_LINE_NUMBER={0}' -f ($idx + 1)

$fragText = [IO.File]::ReadAllText($frag, [Text.Encoding]::UTF8)
$fragNorm = ($fragText -replace "`r`n", "`n") -replace "`n", "`r`n"
$ins = $fragNorm -split "`r`n"
if ($ins[$ins.Length - 1] -eq '') { $ins = $ins[0..($ins.Length - 2)] }
'INSERT_LINES={0}' -f $ins.Length

$newAll = @($lines[0..$idx]) + @($ins) + @($lines[($idx + 1)..($lines.Length - 1)])
$newText = $newAll -join "`r`n"
[IO.File]::WriteAllBytes($gaps, [Text.Encoding]::UTF8.GetBytes($newText))

$post = [IO.File]::ReadAllBytes($gaps)
Report $post 'POST'
'DELTA_BYTES={0}' -f ($post.Length - $pre.Length)

# reversibility: rebuild text without the inserted lines and compare with PRE
$back = @($lines[0..$idx]) + @($lines[($idx + 1)..($lines.Length - 1)])
$backBytes = [Text.Encoding]::UTF8.GetBytes(($back -join "`r`n"))
'EQUALS_PRE={0}' -f (Same $backBytes $pre)
