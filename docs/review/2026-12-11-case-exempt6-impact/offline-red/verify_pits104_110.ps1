# Post-write verification with CORRECT denominators (whole-file vs fragment counts were mixed in the writer).
# Read-only: no writes, no cargo.
$ErrorActionPreference = 'Stop'
$CH_KENG = [string][char]0x5751
$CH_COLON = [string][char]0xFF1A
$CH_FUZHU = [string][char]0x9644 + [string][char]0x6CE8
$CH_YUANXING = [string][char]0x539F + [string][char]0x884C
$RE_PIT = '(?m)^### ' + $CH_KENG + ' 1\d\d' + $CH_COLON
$RE_ANNEX = '(?m)^### ' + $CH_KENG + ' (100|98) ' + $CH_FUZHU
$RE_CITED = '(?m)^  - ' + $CH_YUANXING + ' \d+' + $CH_COLON

function Get-ShaHex([byte[]]$Bytes) {
    $H = (New-Object Security.Cryptography.SHA256Managed).ComputeHash($Bytes)
    return (-join ($H | ForEach-Object { $_.ToString('x2') })).ToUpper()
}
$Snap = (Get-ChildItem -LiteralPath '.\docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance' -Filter 'kernel-notes.md.BASE-before-pit104-110.*' |
    Sort-Object LastWriteTime | Select-Object -Last 1).FullName
$Frag = (Resolve-Path -LiteralPath '.\docs\review\2026-12-11-case-exempt6-impact\offline-red\_pit104-110-append.v2.txt').Path
$Target = (Resolve-Path -LiteralPath '.\docs\kernel-notes.md').Path

[byte[]]$A = [IO.File]::ReadAllBytes($Snap)
[byte[]]$B = [IO.File]::ReadAllBytes($Target)
[byte[]]$F = [IO.File]::ReadAllBytes($Frag)
$TextA = [Text.Encoding]::UTF8.GetString($A)
$TextB = [Text.Encoding]::UTF8.GetString($B)

'A|BYTES=' + $A.Length + '|SHA256=' + (Get-ShaHex $A)
'B|BYTES=' + $B.Length + '|SHA256=' + (Get-ShaHex $B)
'F|BYTES=' + $F.Length + '|SHA256=' + (Get-ShaHex $F)

$Prefix = New-Object byte[] $A.Length
[Array]::Copy($B, 0, $Prefix, 0, $A.Length)
$Diff = -1
for ($Index = 0; $Index -lt $A.Length; $Index++) { if ($A[$Index] -ne $Prefix[$Index]) { $Diff = $Index; break } }
'PREFIX|Same=' + ($Diff -eq -1) + '|FIRST_DIFF=' + $Diff + '|APPENDED=' + ($B.Length - $A.Length)

$Tail = New-Object byte[] ($B.Length - $A.Length)
[Array]::Copy($B, $A.Length, $Tail, 0, $Tail.Length)
'TAIL|BYTES=' + $Tail.Length + '|SHA256=' + (Get-ShaHex $Tail) + '|Equals_FRAGMENT=' + ((Get-ShaHex $Tail) -eq (Get-ShaHex $F))

# correct denominators: delta = baseline + fragment
$PitA = [regex]::Matches($TextA, $RE_PIT).Count
$PitB = [regex]::Matches($TextB, $RE_PIT).Count
$AnnA = [regex]::Matches($TextA, $RE_ANNEX).Count
$AnnB = [regex]::Matches($TextB, $RE_ANNEX).Count
$CitA = [regex]::Matches($TextA, $RE_CITED).Count
$CitB = [regex]::Matches($TextB, $RE_CITED).Count
$PitF = [regex]::Matches([Text.Encoding]::UTF8.GetString($F), $RE_PIT).Count
$AnnF = [regex]::Matches([Text.Encoding]::UTF8.GetString($F), $RE_ANNEX).Count
$CitF = [regex]::Matches([Text.Encoding]::UTF8.GetString($F), $RE_CITED).Count

'PIT_HEADINGS|EXPECT_N=' + ($PitA + $PitF) + '|ACTUAL_N=' + $PitB + '|BASELINE=' + $PitA + '|FRAG=' + $PitF
'ANNEX_HEADINGS|EXPECT_N=' + ($AnnA + $AnnF) + '|ACTUAL_N=' + $AnnB + '|BASELINE=' + $AnnA + '|FRAG=' + $AnnF
'CITED_LINES|EXPECT_N=' + ($CitA + $CitF) + '|ACTUAL_N=' + $CitB + '|BASELINE=' + $CitA + '|FRAG=' + $CitF
if ($PitB -ne ($PitA + $PitF)) { throw 'MISMATCH_PIT' }
if ($AnnB -ne ($AnnA + $AnnF)) { throw 'MISMATCH_ANNEX' }
if ($CitB -ne ($CitA + $CitF)) { throw 'MISMATCH_CITED' }

# each new heading must appear exactly once in the live file (no duplicate append)
foreach ($Num in @('104', '105', '106', '109', '110')) {
    $Title = '### ' + $CH_KENG + ' ' + $Num + $CH_COLON
    $Count = [regex]::Matches($TextB, [regex]::Escape($Title)).Count
    'UNIQUE|' + $Num + '|OCCURRENCES=' + $Count
    if ($Count -ne 1) { throw ('DUPLICATE_OR_MISSING_' + $Num) }
}
foreach ($Num in @('100', '98')) {
    $Title = '### ' + $CH_KENG + ' ' + $Num + ' ' + $CH_FUZHU
    $Count = [regex]::Matches($TextB, [regex]::Escape($Title)).Count
    'UNIQUE_ANNEX|' + $Num + '|OCCURRENCES=' + $Count
    if ($Count -ne 1) { throw ('DUPLICATE_OR_MISSING_ANNEX_' + $Num) }
}
# old pits must still be intact (锚定既有条目不被动过)
foreach ($Num in @('103', '100', '98')) {
    $Title = '### ' + $CH_KENG + ' ' + $Num
    'EXISTING_TITLE|' + $Num + '|OCCURRENCES=' + [regex]::Matches($TextB, [regex]::Escape($Title)).Count
}
'RESULT=PASS'
