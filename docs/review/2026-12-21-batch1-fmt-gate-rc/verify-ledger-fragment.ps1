$ErrorActionPreference = 'Stop'
$sha = 'C7AA3A66B5CFFEA0F1F49EE71B1F400C2F02B6EB225C98A02D391A3E89436B9D'
$unkMarkers = @('unknown', 'unverified', '未验证', '未登记', '未知', 'tbd', '?')
$path = '/workspace/TensorLab-mi71x9xb/docs/review/2026-12-21-batch1-fmt-gate-rc/exe-ledger-c7aa3a66.fragment.md'

$found = $false
$cellsOut = $null
foreach ($line in (Get-Content $path -Encoding UTF8)) {
  if ($line -notmatch '^\s*\|') { continue }
  $cells = @($line.Trim().Trim('|').Split('|') | ForEach-Object { $_.Trim() })
  if ($cells.Count -lt 7) { continue }
  $c0 = ($cells[0] -replace '`', '').Trim().ToUpper()
  if ($c0 -eq $sha) { $found = $true; $cellsOut = $cells; break }
}
"ledgerFound = $found"
if ($found) {
  $tree = $cellsOut[5]
  $tl = $tree.ToLowerInvariant()
  $hits = @($unkMarkers | Where-Object { $tl.Contains($_) })
  "cells       = $($cellsOut.Count)"
  "c0Len       = $(($cellsOut[0] -replace '`','').Trim().Length)"
  "treeHits    = $(if ($hits.Count -gt 0) { $hits -join ', ' } else { '(none)' })"
  "treeKnown   = $(($found) -and ($tree -ne '') -and ($hits.Count -eq 0))"
}
