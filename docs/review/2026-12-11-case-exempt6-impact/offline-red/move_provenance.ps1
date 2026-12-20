# move_provenance.ps1  (ASCII only: PS 5.1 + GBK console)
# Moves the two PRE-original files out of %TEMP% into the repo-internal provenance folder,
# preserving mtime, verifying sha256 equality BEFORE deleting the %TEMP% copies.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$prov = Join-Path $root 'docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance'
if (-not (Test-Path $prov)) { New-Item -ItemType Directory -Path $prov -Force | Out-Null }
$src = Join-Path $env:TEMP 'tensorlab-pre-20261211'
"SRC=$src"
"DST=$prov"

function Seven([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  $h = ([Security.Cryptography.SHA256]::Create().ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join ''
  return @{ Len = $b.Length; Sha = $h }
}

$names = @('lang.json.orig', 'parity_case_dedup.cjs.orig')
$allOk = $true
foreach ($n in $names) {
  $s = Join-Path $src $n
  if (-not (Test-Path $s)) { "MISSING_IN_TEMP=$n"; $allOk = $false; continue }
  $d = Join-Path $prov $n
  [IO.File]::Copy($s, $d, $true)
  $mt = (Get-Item $s).LastWriteTimeUtc
  [IO.File]::SetLastWriteTimeUtc($d, $mt)
  $a = Seven $s
  $b = Seven $d
  $mtSrc = (Get-Item $s).LastWriteTimeUtc.ToString('o')
  $mtDst = (Get-Item $d).LastWriteTimeUtc.ToString('o')
  $eq = ($a.Sha -eq $b.Sha) -and ($a.Len -eq $b.Len) -and ($mtSrc -eq $mtDst)
  '{0}: SRC {1} B {2} mtime={3}' -f $n, $a.Len, $a.Sha, $mtSrc
  '{0}: DST {1} B {2} mtime={3}' -f $n, $b.Len, $b.Sha, $mtDst
  'EQUAL_AFTER_COPY={0}' -f $eq
  if (-not $eq) { $allOk = $false; continue }
  Remove-Item $s -Force
  'TEMP_ORIGINAL_DELETED={0}' -f $n
}
'TEMP_DIR_EXISTS={0}' -f (Test-Path $src)
if (Test-Path $src) {
  $left = (Get-ChildItem $src -File -Force | Measure-Object).Count
  'TEMP_FILES_LEFT={0}' -f $left
} else {
  'TEMP_FILES_LEFT=0'
}
'ALL_EQUAL={0}' -f $allOk
