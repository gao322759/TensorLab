# append_k85_2.ps1  (ASCII only on purpose: PS 5.1 + GBK console)
# Appends one CRLF-normalized block to docs\gaps.md, then prints the seven elements
# and proves reversibility by removing exactly the appended bytes and comparing to PRE.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$gaps = Join-Path $root 'docs\gaps.md'
$frag = Join-Path $PSScriptRoot '_k85-append-2.md'
$pre3 = Join-Path $PSScriptRoot '_gaps.md.PRE3'

function Seven([byte[]]$b, [string]$tag) {
  $sha = [Security.Cryptography.SHA256]::Create().ComputeHash($b)
  $h = ($sha | ForEach-Object { $_.ToString('X2') }) -join ''
  $lf = 0; $cr = 0; $bare = 0
  for ($i = 0; $i -lt $b.Length; $i++) {
    if ($b[$i] -eq 0x0A) { $lf++; if ($i -eq 0 -or $b[$i - 1] -ne 0x0D) { $bare++ } }
    elseif ($b[$i] -eq 0x0D) { $cr++ }
  }
  $bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
  $crlf = $lf - $bare
  $lone = $cr - $crlf
  '{0}: BYTES={1} SHA256={2} LF={3} CR={4} BARE_LF={5} BOM={6} CRLF={7} LONE_CR={8}' -f $tag, $b.Length, $h, $lf, $cr, $bare, $bom, $crlf, $lone
  return @{ Bytes = $b.Length; Sha = $h; Lf = $lf; Cr = $cr; Bare = $bare; Bom = $bom }
}

$preBytes = [IO.File]::ReadAllBytes($gaps)
$p1 = Seven $preBytes 'PRE'
[IO.File]::WriteAllBytes($pre3, $preBytes)

$text = [IO.File]::ReadAllText($frag, [Text.Encoding]::UTF8)
$norm = ($text -replace "`r`n", "`n") -replace "`n", "`r`n"
$append = [Text.Encoding]::UTF8.GetBytes($norm)

$out = New-Object byte[] ($preBytes.Length + $append.Length)
[Array]::Copy($preBytes, 0, $out, 0, $preBytes.Length)
[Array]::Copy($append, 0, $out, $preBytes.Length, $append.Length)
[IO.File]::WriteAllBytes($gaps, $out)

$postBytes = [IO.File]::ReadAllBytes($gaps)
$p2 = Seven $postBytes 'POST'
'DELTA_BYTES={0} (appended={1})' -f ($postBytes.Length - $preBytes.Length), $append.Length

# reversibility: drop exactly the appended tail and compare with PRE
$back = New-Object byte[] $append.Length
[Array]::Copy($postBytes, $postBytes.Length - $append.Length, $back, 0, $append.Length)
$equals = ($back.Length -eq $append.Length)
for ($i = 0; $i -lt $append.Length; $i++) { if ($back[$i] -ne $append[$i]) { $equals = $false; break } }
$trim = New-Object byte[] ($postBytes.Length - $append.Length)
[Array]::Copy($postBytes, 0, $trim, 0, $trim.Length)
$same = ($trim.Length -eq $preBytes.Length)
if ($same) { for ($i = 0; $i -lt $trim.Length; $i++) { if ($trim[$i] -ne $preBytes[$i]) { $same = $false; break } } }
'TAIL_BYTES_MATCH={0}' -f $equals
'EQUALS_PRE={0}' -f $same
'IDENTITY_CRLF={0}' -f (($p2.Lf - $p2.Bare) -eq $p2.Cr)
