# restructure_k80.ps1  (ASCII only: PS 5.1 reads .ps1 as GBK, so no CJK here)
# Replaces gaps.md lines 899..932 (the three K80 blocks + trailing blank) with one ledger table.
# Before writing: snapshots the whole file; extracts the old block verbatim to provenance.
# After writing: proves byte-level reversibility (prefix + old block + suffix == PRE bytes).
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$gaps = Join-Path $root 'docs\gaps.md'
$prov = Join-Path $root 'docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance'
$frag = Join-Path $PSScriptRoot '_k80-ledger.md'
$hdrFile = Join-Path $PSScriptRoot '_k80-extract-header.md'
if (-not (Test-Path $prov)) { New-Item -ItemType Directory -Path $prov -Force | Out-Null }

function Seven([byte[]]$b, [string]$tag) {
  $h = ([Security.Cryptography.SHA256]::Create().ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join ''
  $lf = 0; $cr = 0; $bare = 0
  for ($i = 0; $i -lt $b.Length; $i++) {
    if ($b[$i] -eq 0x0A) { $lf++; if ($i -eq 0 -or $b[$i - 1] -ne 0x0D) { $bare++ } }
    elseif ($b[$i] -eq 0x0D) { $cr++ }
  }
  $bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF)
  Write-Output ('{0}: BYTES={1} SHA256={2} LF={3} CR={4} BARE_LF={5} BOM={6} PREFIX8={7} SUFFIX8={8}' -f $tag, $b.Length, $h, $lf, $cr, $bare, $bom, $h.Substring(0, 8), $h.Substring(56))
  return $h
}

$preBytes = [IO.File]::ReadAllBytes($gaps)
$preSha = Seven $preBytes 'PRE'
$snap = Join-Path $prov 'gaps.md.K80PRE'
[IO.File]::WriteAllBytes($snap, $preBytes)
$snapSha = (([Security.Cryptography.SHA256]::Create().ComputeHash([IO.File]::ReadAllBytes($snap)) | ForEach-Object { $_.ToString('X2') }) -join '')
'SNAPSHOT_MATCHES_PRE={0} path={1}' -f ($snapSha -eq $preSha), $snap

$text = [IO.File]::ReadAllText($gaps, [Text.Encoding]::UTF8)
$lines = $text -split "`r`n"
'TOTAL_LINES={0}' -f $lines.Length
$startIdx = 898
$endIdx = 931
if ($lines[$startIdx] -notmatch '^### K80') { throw 'ANCHOR_MISMATCH_899' }
if ($lines[$endIdx].Trim() -ne '') { throw 'ANCHOR_MISMATCH_932_not_blank' }
if ($lines[$endIdx + 1] -notmatch '^### K81') { throw 'ANCHOR_MISMATCH_933_not_K81' }
'ANCHOR_OK: 899=K80 heading, 932=blank, 933=K81 heading'

$oldBlock = $lines[$startIdx..$endIdx]
$prefix = $lines[0..($startIdx - 1)]
$suffix = $lines[($endIdx + 1)..($lines.Length - 1)]
'OLD_BLOCK_LINES={0}' -f $oldBlock.Length

$hdrText = [IO.File]::ReadAllText($hdrFile, [Text.Encoding]::UTF8)
$hdrNorm = ($hdrText -replace "`r`n", "`n") -replace "`n", "`r`n"
$extText = $hdrNorm + "`r`n" + (($oldBlock -join "`r`n"))
$ext = Join-Path $prov 'gaps-K80-three-blocks-PRE.md'
[IO.File]::WriteAllBytes($ext, [Text.Encoding]::UTF8.GetBytes($extText))
'EXTRACT_WRITTEN={0}' -f $ext

$fragText = [IO.File]::ReadAllText($frag, [Text.Encoding]::UTF8)
$fragNorm = ($fragText -replace "`r`n", "`n") -replace "`n", "`r`n"
$newBlock = $fragNorm -split "`r`n"
if ($newBlock[$newBlock.Length - 1] -eq '') { $newBlock = $newBlock[0..($newBlock.Length - 2)] }
$newBlock = @($newBlock) + @('')
'NEW_BLOCK_LINES={0}' -f $newBlock.Length

$newAll = @($prefix) + @($newBlock) + @($suffix)
$newText = $newAll -join "`r`n"

$backText = (@($prefix) + @($oldBlock) + @($suffix)) -join "`r`n"
$backBytes = [Text.Encoding]::UTF8.GetBytes($backText)
$same = ($backBytes.Length -eq $preBytes.Length)
if ($same) { for ($i = 0; $i -lt $backBytes.Length; $i++) { if ($backBytes[$i] -ne $preBytes[$i]) { $same = $false; break } } }
'REVERSE_EXACT={0}' -f $same
if (-not $same) { throw 'REVERSE_PROOF_FAILED_not_written' }

[IO.File]::WriteAllBytes($gaps, [Text.Encoding]::UTF8.GetBytes($newText))
$postBytes = [IO.File]::ReadAllBytes($gaps)
$postSha = Seven $postBytes 'POST'
'DELTA_BYTES={0}' -f ($postBytes.Length - $preBytes.Length)
'PREFIX_LINES_KEPT={0} SUFFIX_LINES_KEPT={1}' -f $prefix.Length, $suffix.Length
