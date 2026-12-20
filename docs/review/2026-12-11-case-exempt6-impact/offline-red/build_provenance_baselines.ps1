# build_provenance_baselines.ps1  (ASCII only; R23 compliant)
# Writes real BASELINE files (state BEFORE the last change) plus a fresh STATE file per document,
# and verifies every reconstructed baseline against the sha recorded at write time.
# gaps.md is not append-only, so its baseline is rebuilt by applying the INVERSE of the three
# K89 text replacements (new -> old), then checked against the recorded sha.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$Prov = Join-Path $root 'docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance'
$Stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')

$GapsPath = Join-Path $root 'docs\gaps.md'
$MetaPath = Join-Path $root 'docs\review\2026-12-09-final-regate\META-RULES.md'
$KernelPath = Join-Path $root 'docs\kernel-notes.md'

function Sha([byte[]]$b) {
  return ((([Security.Cryptography.SHA256]::Create().ComputeHash($b)) | ForEach-Object { $_.ToString('X2') }) -join '')
}
function Same([byte[]]$a, [byte[]]$b) {
  if ($a.Length -ne $b.Length) { return $false }
  for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { return $false } }
  return $true
}

# --- 1) gaps: baseline before the three K89 replacements (inverse text substitution) ---
$GapsText = [IO.File]::ReadAllText($GapsPath, [Text.Encoding]::UTF8)
$Pairs = @(
  @{ new = '_k89-h-new.txt';  old = '_k89-h-old.txt'  },
  @{ new = '_k89-c1-new.txt'; old = '_k89-c1-old.txt' },
  @{ new = '_k89-c2-new.txt'; old = '_k89-c2-old.txt' }
)
foreach ($p in $Pairs) {
  $nt = [IO.File]::ReadAllText((Join-Path $PSScriptRoot $p.new), [Text.Encoding]::UTF8)
  $ot = [IO.File]::ReadAllText((Join-Path $PSScriptRoot $p.old), [Text.Encoding]::UTF8)
  $nt = (($nt -replace "`r`n", "`n") -replace "`r", "`n").TrimEnd("`n") -replace "`n", "`r`n"
  $ot = (($ot -replace "`r`n", "`n") -replace "`r", "`n").TrimEnd("`n") -replace "`n", "`r`n"
  $idx = $GapsText.IndexOf($nt, [StringComparison]::Ordinal)
  'INVERSE_PAIR={0} EXPECT_MATCHES=1 ACTUAL_INDEX={1}' -f $p.new, $idx
  if ($idx -lt 0) { throw ('INVERSE_FAILED: new text not found for ' + $p.new) }
  $GapsText = $GapsText.Substring(0, $idx) + $ot + $GapsText.Substring($idx + $nt.Length)
}
$BaseK89Bytes = [Text.Encoding]::UTF8.GetBytes($GapsText)
$RecK89Len = 270536
$RecK89Sha = '6D60D61EE53DA4170AB2503382E08D97EABB07A2770652203FE03C0D05D80FBF'
'GAPS_BASE_BEFORE_K89X3 LEN={0} SHA={1} MATCH_RECORDED={2}' -f $BaseK89Bytes.Length, (Sha $BaseK89Bytes), ((Sha $BaseK89Bytes) -eq $RecK89Sha -and $BaseK89Bytes.Length -eq $RecK89Len)
$OutBaseK89 = Join-Path $Prov ('gaps.md.BASE-before-K89x3.' + $Stamp)
[IO.File]::WriteAllBytes($OutBaseK89, $BaseK89Bytes)
'WROTE={0} LEN={1} SHA={2}' -f $OutBaseK89, $BaseK89Bytes.Length, (Sha ([IO.File]::ReadAllBytes($OutBaseK89)))

# --- 2) gaps: baseline before the K89 append (prefix of the above) ---
$RecK89AppLen = 267467
$RecK89AppSha = 'C3061890189D41659ED32B11E1E010058CF1087BE69C461F4CBC93042C82583E'
$BaseApp = New-Object byte[] $RecK89AppLen
[Array]::Copy($BaseK89Bytes, 0, $BaseApp, 0, $RecK89AppLen)
'GAPS_BASE_BEFORE_K89APP LEN={0} SHA={1} MATCH_RECORDED={2}' -f $BaseApp.Length, (Sha $BaseApp), ((Sha $BaseApp) -eq $RecK89AppSha)
$OutBaseApp = Join-Path $Prov ('gaps.md.BASE-before-K89append.' + $Stamp)
[IO.File]::WriteAllBytes($OutBaseApp, $BaseApp)

# --- 3) META-RULES: baseline = pure-append prefix ---
$RecMetaLen = 80692
$RecMetaSha = '93AD21D52862E1390FAD441F1A79B09799DAD631CBB7942074DBAC3E4F22E31E'
$MetaBytes = [IO.File]::ReadAllBytes($MetaPath)
$BaseMeta = New-Object byte[] $RecMetaLen
[Array]::Copy($MetaBytes, 0, $BaseMeta, 0, $RecMetaLen)
'META_BASE LEN={0} SHA={1} MATCH_RECORDED={2}' -f $BaseMeta.Length, (Sha $BaseMeta), ((Sha $BaseMeta) -eq $RecMetaSha)
$OutBaseMeta = Join-Path $Prov ('META-RULES.md.BASE-before-R8b.' + $Stamp)
[IO.File]::WriteAllBytes($OutBaseMeta, $BaseMeta)

# --- 4) kernel-notes: baseline = pure-append prefix ---
$RecKernLen = 243250
$RecKernSha = '5703201712143A2A19378AFB053EDD56F2935C80BDFECDA8AFF0AD3EF84AF614'
$KernBytes = [IO.File]::ReadAllBytes($KernelPath)
$BaseKern = New-Object byte[] $RecKernLen
[Array]::Copy($KernBytes, 0, $BaseKern, 0, $RecKernLen)
'KERNEL_BASE LEN={0} SHA={1} MATCH_RECORDED={2}' -f $BaseKern.Length, (Sha $BaseKern), ((Sha $BaseKern) -eq $RecKernSha)
$OutBaseKern = Join-Path $Prov ('kernel-notes.md.BASE-before-pit102.' + $Stamp)
[IO.File]::WriteAllBytes($OutBaseKern, $BaseKern)

# --- 5) fresh STATE files for the current content ---
foreach ($pair in @(@{ p = $GapsPath; n = 'gaps.md' }, @{ p = $MetaPath; n = 'META-RULES.md' }, @{ p = $KernelPath; n = 'kernel-notes.md' })) {
  $bytes = [IO.File]::ReadAllBytes($pair.p)
  $out = Join-Path $Prov ($pair.n + '.STATE.' + $Stamp)
  [IO.File]::WriteAllBytes($out, $bytes)
  $back = [IO.File]::ReadAllBytes($out)
  'STATE {0} LEN={1} SHA={2} ROUNDTRIP_Same={3}' -f $pair.n, $back.Length, (Sha $back), (Same $bytes $back)
}
'STAMP={0}' -f $Stamp
