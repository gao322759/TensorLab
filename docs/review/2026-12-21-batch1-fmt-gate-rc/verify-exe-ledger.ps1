# 台账解析自检（2026-12-21 platform-eng-lead）
# 目的：按 tools/gates.ps1 -Stage asserts 的**真实**取数逻辑，验证 docs/testing/exe-ledger.md
#       ① 行数/哈希可自证；② 每行第 1 列都是连续 64 位十六进制（否则门禁取不到）；
#       ③ C7AA3A66 行存在且唯一；④ 该行树状态不含 fail-closed 标记（可判「已知」）。
$ErrorActionPreference = 'Stop'
$ledger = '/workspace/TensorLab-mi71x9xb/docs/testing/exe-ledger.md'
$sha = 'C7AA3A66B5CFFEA0F1F49EE71B1F400C2F02B6EB225C98A02D391A3E89436B9D'
$unkMarkers = @('unknown', 'unverified', '未验证', '未登记', '未知', 'tbd', '?')

$all = Get-Content $ledger -Encoding UTF8
"文件行数            = $($all.Count)"
"文件 sha256         = $((Get-FileHash $ledger -Algorithm SHA256).Hash)"
"文件字节            = $((Get-Item $ledger).Length)"

$ids = New-Object System.Collections.ArrayList
$bad = New-Object System.Collections.ArrayList
$hit = $null
foreach ($line in $all) {
  if ($line -notmatch '^\s*\|') { continue }
  $cells = @($line.Trim().Trim('|').Split('|') | ForEach-Object { $_.Trim() })
  if ($cells.Count -lt 7) { continue }
  $c0 = ($cells[0] -replace '`', '').Trim().ToUpper()
  # 表头 / 分隔行不是数据行：`SHA-256` 与 `---` 按约定跳过（gates.ps1 也只按 SHA 全等命中，不会被它们误触）
  if ($c0 -eq 'SHA-256' -or $c0 -match '^-+$') { continue }
  if ($c0 -notmatch '^[0-9A-F]{64}$') { [void]$bad.Add($c0); continue }
  [void]$ids.Add($c0)
  if ($c0 -eq $sha) { $hit = $cells }
}
"主表数据行数        = $($ids.Count)"
"非 64 位十六进制的行 = $(if ($bad.Count -gt 0) { $bad -join ', ' } else { '(none)' })"
"重复 SHA 行数       = $($ids.Count - $($ids | Select-Object -Unique).Count)"
"C7AA3A66 命中       = $($null -ne $hit)"
if ($hit) {
  $tree = $hit[5]
  $hits = @($unkMarkers | Where-Object { $tree.ToLowerInvariant().Contains($_) })
  "该行列数            = $($hit.Count)"
  "该行字节/ mtime     = $($hit[1]) / $($hit[2])"
  "树状态命中标记      = $(if ($hits.Count -gt 0) { $hits -join ', ' } else { '(none)' })"
  "树状态可判已知      = $(($tree -ne '') -and ($hits.Count -eq 0))"
}
