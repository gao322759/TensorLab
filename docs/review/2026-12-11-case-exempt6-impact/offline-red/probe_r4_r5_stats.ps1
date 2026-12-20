# Pure-ASCII probe: seven-element stats for the R4/R5 provenance set.
# Root derived from $PSScriptRoot so no CJK literal ever enters this file (R23).
$RootDir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$TruthDir = Join-Path $RootDir 'docs\review\2026-12-11-imnoise-int16-poisson-truth'
$DocsDir  = Join-Path $RootDir 'docs'

function Get-FileStats([string]$FilePath) {
  if (-not (Test-Path -LiteralPath $FilePath)) { Write-Host ('MISSING ' + $FilePath); return }
  $FileBytes = [IO.File]::ReadAllBytes($FilePath)
  $LfCount = 0; $CrCount = 0; $BareLfCount = 0
  for ($ByteIdx = 0; $ByteIdx -lt $FileBytes.Length; $ByteIdx++) {
    if ($FileBytes[$ByteIdx] -eq 10) {
      $LfCount++
      if ($ByteIdx -eq 0 -or $FileBytes[$ByteIdx - 1] -ne 13) { $BareLfCount++ }
    } elseif ($FileBytes[$ByteIdx] -eq 13) { $CrCount++ }
  }
  $CrlfCount = $LfCount - $BareLfCount
  $LoneCrCount = $CrCount - $CrlfCount
  $HasBom = ($FileBytes.Length -ge 3 -and $FileBytes[0] -eq 0xEF -and $FileBytes[1] -eq 0xBB -and $FileBytes[2] -eq 0xBF)
  $ShaEngine = [Security.Cryptography.SHA256]::Create()
  $HashBytes = $ShaEngine.ComputeHash($FileBytes)
  $ShaHex = -join ($HashBytes | ForEach-Object { $_.ToString('X2') })
  $ItemInfo = Get-Item -LiteralPath $FilePath
  $OffsetSpan = [TimeZoneInfo]::Local.GetUtcOffset($ItemInfo.LastWriteTime)
  Write-Host ('FILE  ' + (Split-Path -Leaf $FilePath))
  Write-Host ('  BYTES={0} LF={1} CR={2} BARE_LF={3} CRLF={4} LONE_CR={5} BOM={6}' -f $FileBytes.Length, $LfCount, $CrCount, $BareLfCount, $CrlfCount, $LoneCrCount, $HasBom)
  Write-Host ('  SHA256=' + $ShaHex)
  Write-Host ('  MTIME_LOCAL=' + $ItemInfo.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff') + ' ' + $OffsetSpan.ToString())
}

Write-Host '--- truth dir ---'
foreach ($NameItem in @(
  'WIRING2-LOC-R4.md',
  'WIRING2-LOC-R5.md',
  'SEVEN-ELEMENTS-WIRING2-LOC4.txt',
  'SEVEN-ELEMENTS-WIRING2-LOC5.txt',
  'K89-TEXT-R1.md'
)) {
  Get-FileStats (Join-Path $TruthDir $NameItem)
}
Write-Host '--- docs ---'
Get-FileStats (Join-Path $DocsDir 'gaps.md')
Get-FileStats (Join-Path $DocsDir 'kernel-notes.md')
