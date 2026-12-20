# Self-check: the field-assign type-error message must be generated at EXACTLY one place
# in production source (third_party\runmat\**\src\**\*.rs).
# ASCII-only on purpose: PS 5.1 reads .ps1 as ANSI, so the CJK anchor is built from codepoints.
param(
  [string]$Root = '',
  [int]$ExpectN = 1
)
$ErrorActionPreference = 'Stop'
if([string]::IsNullOrEmpty($Root)){
  # F:\ + <project name, 4 CJK codepoints U+8F6F U+4EF6 U+5F00 U+53D1> + \TensorLab\third_party\runmat
  $Root = 'F:\' + (-join ([char]0x8F6F,[char]0x4EF6,[char]0x5F00,[char]0x53D1)) + '\TensorLab\third_party\runmat'
}
# anchor = the Chinese message fragment (10 CJK codepoints, see the char list below)
$anchor = -join ([char]0x4E0D,[char]0x652F,[char]0x6301,[char]0x4F7F,[char]0x7528,[char]0x70B9,[char]0x8FDB,[char]0x884C,[char]0x7D22,[char]0x5F15)
# full-template tail also checked as a line-level confirmation (U+7684 U+53D8 U+91CF)
$tail = -join ([char]0x7684,[char]0x53D8,[char]0x91CF)

if(-not (Test-Path $Root)){ "ABORT ROOT_NOT_FOUND=$Root"; exit 2 }
$prod = New-Object 'System.Collections.Generic.List[string]'
foreach($f in [IO.Directory]::EnumerateFiles($Root,'*.rs',[IO.SearchOption]::AllDirectories)){
  $rel = $f.Substring($Root.Length + 1)
  if($rel -match '(^|\\)tests\\')    { continue }
  if($rel -match '(^|\\)examples\\') { continue }
  if($rel -notmatch '(^|\\)src\\')   { continue }
  $prod.Add($f)
}
$scanned = $prod.Count
if($scanned -le 0){ "ABORT SCANNED_FILES=0 (denominator empty: do not treat as 'unique')"; exit 2 }

$hits = New-Object 'System.Collections.Generic.List[string]'
$implausible = New-Object 'System.Collections.Generic.List[string]'
foreach($f in $prod){
  $lineNo = 0
  foreach($line in [IO.File]::ReadLines($f)){
    $lineNo++
    if($line.Contains($anchor)){
      $rel = $f.Substring($Root.Length + 1)
      $hits.Add("$rel`:$lineNo")
      if(-not $line.Contains($tail)){ $implausible.Add("$rel`:$lineNo") }
    }
  }
}
"SCANNED_FILES=$scanned"
"EXPECT_N=$ExpectN"
"ACTUAL_N=$($hits.Count)"
foreach($h in $hits){ "HIT=$h" }
"NOW=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')"
if($implausible.Count -gt 0){
  foreach($p in $implausible){ "TAIL_MISSING=$p" }
  "ABORT TEMPLATE_MAY_BE_SPLIT_ACROSS_LINES"
  exit 2
}
if($hits.Count -ne $ExpectN){
  if($hits.Count -eq 0){ "FAIL ACTUAL_N=0 (grep may be missing the template: split across lines?)" }
  else { "FAIL ACTUAL_N=$($hits.Count) EXPECT_N=$ExpectN" }
  exit 1
}
"PASS ACTUAL_N=$($hits.Count)"
exit 0
