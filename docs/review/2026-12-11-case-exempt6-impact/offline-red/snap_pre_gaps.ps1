# snap_pre_gaps.ps1  (ASCII only)  -- R24 addendum: a real PRE byte snapshot before any write.
# Copies the target to the provenance dir under a .BASE-before-<label>.<stamp> name and proves the
# copy is byte-identical to the source (two independent disk reads, no length arithmetic).
param([string]$TargetName = 'gaps.md', [string]$Label = 'K89land')
$ErrorActionPreference = 'Stop'
$RootDir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$DocsDir = Join-Path $RootDir 'docs'
$ProvDir = Join-Path $RootDir 'docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance'
$TargetPath = Join-Path $DocsDir $TargetName
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$DestPath = Join-Path $ProvDir ($TargetName + '.BASE-before-' + $Label + '.' + $Stamp)

function Sha([byte[]]$Bytes) { return ([Security.Cryptography.SHA256]::Create().ComputeHash($Bytes) | ForEach-Object { $_.ToString('X2') }) -join '' }
function Same([byte[]]$First, [byte[]]$Second) {
  if ($First.Length -ne $Second.Length) { return $false }
  for ($Pos = 0; $Pos -lt $First.Length; $Pos++) { if ($First[$Pos] -ne $Second[$Pos]) { return $false } }
  return $true
}
function Stats([byte[]]$Bytes) {
  $LfCount = 0; $CrCount = 0; $BareLf = 0
  for ($Pos = 0; $Pos -lt $Bytes.Length; $Pos++) {
    if ($Bytes[$Pos] -eq 10) { $LfCount++; if ($Pos -eq 0 -or $Bytes[$Pos - 1] -ne 13) { $BareLf++ } }
    elseif ($Bytes[$Pos] -eq 13) { $CrCount++ }
  }
  return @{ Lf = $LfCount; Cr = $CrCount; Bare = $BareLf; Bom = ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF); Sha = (Sha $Bytes); Len = $Bytes.Length }
}

$SourceBytes = [IO.File]::ReadAllBytes($TargetPath)
if (-not (Test-Path -LiteralPath $ProvDir)) { throw ('MISSING provenance dir: ' + $ProvDir) }
[IO.File]::WriteAllBytes($DestPath, $SourceBytes)
$CopyBytes = [IO.File]::ReadAllBytes($DestPath)
$Src = Stats $SourceBytes
$Cpy = Stats $CopyBytes
'SNAPSHOT_NAME=' + (Split-Path -Leaf $DestPath)
'SOURCE_PATH=' + $TargetPath
'SOURCE BYTES={0} LF={1} CR={2} BARE_LF={3} BOM={4}' -f $Src.Len, $Src.Lf, $Src.Cr, $Src.Bare, $Src.Bom
'SOURCE_SHA=' + $Src.Sha
'COPY   BYTES={0} LF={1} CR={2} BARE_LF={3} BOM={4}' -f $Cpy.Len, $Cpy.Lf, $Cpy.Cr, $Cpy.Bare, $Cpy.Bom
'COPY_SHA  =' + $Cpy.Sha
'SNAPSHOT_Same()=' + (Same $SourceBytes $CopyBytes)
$LastTwo = '{0:X2}{1:X2}' -f $CopyBytes[$CopyBytes.Length - 2], $CopyBytes[$CopyBytes.Length - 1]
'LAST_TWO_BYTES=' + $LastTwo
if (-not (Same $SourceBytes $CopyBytes)) { throw 'SNAPSHOT_NOT_IDENTICAL' }
