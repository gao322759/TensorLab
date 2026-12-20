# Independent verification of the pit 111/112/113 append (does not reuse writer functions).
# ASCII-only; CJK built from code points.
$ErrorActionPreference = 'Stop'

$CH_RUAN = [char]0x8F6F; $CH_JIAN = [char]0x4EF6; $CH_KAI = [char]0x5F00; $CH_FA = [char]0x53D1
$CH_KENG = [char]0x5751; $CH_COLON = [char]0xFF1A; $CH_YUAN = [char]0x539F; $CH_XING = [char]0x884C
$ProjRoot = 'F:\' + $CH_RUAN + $CH_JIAN + $CH_KAI + $CH_FA + '\TensorLab'
$KnPath = $ProjRoot + '\docs\kernel-notes.md'
$FragPath = $ProjRoot + '\docs\review\2026-12-11-case-exempt6-impact\offline-red\_pit111-113-append.txt'
$SnapPath = $ProjRoot + '\docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance\kernel-notes.md.BASE-before-pit111-113.20261211-084456'

function Read-Shared([string]$Path) {
    $Fs = [IO.File]::Open($Path, 'Open', 'Read', ([IO.FileShare]'ReadWrite,Delete'))
    try { $Buf = New-Object IO.MemoryStream; $Fs.CopyTo($Buf); return $Buf.ToArray() } finally { $Fs.Dispose() }
}
function LineStats([byte[]]$Bytes) {
    $Lf = 0; $Cr = 0; $BareLf = 0
    for ($i = 0; $i -lt $Bytes.Length; $i++) {
        if ($Bytes[$i] -eq 10) { $Lf++; if ($i -eq 0 -or $Bytes[$i - 1] -ne 13) { $BareLf++ } }
        if ($Bytes[$i] -eq 13) { $Cr++ }
    }
    $Bom = 'False'; if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 239 -and $Bytes[1] -eq 187 -and $Bytes[2] -eq 191) { $Bom = 'True' }
    return 'BYTES=' + $Bytes.Length + '|LF=' + $Lf + '|CR=' + $Cr + '|BARE_LF=' + $BareLf + '|BOM=' + $Bom
}

[byte[]]$Live = Read-Shared $KnPath
[byte[]]$Frag = Read-Shared $FragPath
[byte[]]$Snap = Read-Shared $SnapPath

'KN_LIVE|' + (LineStats $Live) + '|SHA256=' + (Get-FileHash -LiteralPath $KnPath -Algorithm SHA256).Hash
'KN_SNAPSHOT|' + (LineStats $Snap) + '|SHA256=' + (Get-FileHash -LiteralPath $SnapPath -Algorithm SHA256).Hash
'FRAG|' + (LineStats $Frag) + '|SHA256=' + (Get-FileHash -LiteralPath $FragPath -Algorithm SHA256).Hash
'KN_LIVE_MTIME=' + (Get-Item -LiteralPath $KnPath).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff')
'KN_SNAP_MTIME=' + (Get-Item -LiteralPath $SnapPath).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff')

# append-only: live[0..snapLen-1] == snap ; live[snapLen..] == frag
$PrefixSame = 'True'; $FirstDiff = -1
for ($i = 0; $i -lt $Snap.Length; $i++) { if ($Live[$i] -ne $Snap[$i]) { $PrefixSame = 'False'; $FirstDiff = $i; break } }
'PREFIX_BYTES_EQUAL_TO_SNAPSHOT|Same=' + $PrefixSame + '|SNAPSHOT_LEN=' + $Snap.Length + '|FIRST_DIFF=' + $FirstDiff

$TailLen = $Live.Length - $Snap.Length
$TailSame = 'True'; $TailFirstDiff = -1
if ($TailLen -ne $Frag.Length) { $TailSame = 'False'; $TailFirstDiff = 'LEN_MISMATCH' } else {
    for ($i = 0; $i -lt $Frag.Length; $i++) { if ($Live[$Snap.Length + $i] -ne $Frag[$i]) { $TailSame = 'False'; $TailFirstDiff = $i; break } }
}
'TAIL_BYTES_EQUAL_TO_FRAGMENT|Same=' + $TailSame + '|FRAG_BYTES=' + $Frag.Length + '|TAIL_BYTES=' + $TailLen + '|FIRST_DIFF=' + $TailFirstDiff

# line-based independent count (no regex): split on 0x0A
$LiveLines = [Text.Encoding]::UTF8.GetString($Live) -split "`n"
$FragLines = [Text.Encoding]::UTF8.GetString($Frag) -split "`n"
$SnapLines = [Text.Encoding]::UTF8.GetString($Snap) -split "`n"

$LivePit = @($LiveLines | Where-Object { $_.StartsWith('### ' + $CH_KENG + ' ') }).Count
$SnapPit = @($SnapLines | Where-Object { $_.StartsWith('### ' + $CH_KENG + ' ') }).Count
$FragPit = @($FragLines | Where-Object { $_.StartsWith('### ' + $CH_KENG + ' ') }).Count
'PIT_HEADING_LINE_COUNT_SAME_ACROSS_SETS|EXPECT_N=' + ($SnapPit + $FragPit) + '|ACTUAL_N=' + $LivePit + '|SNAPSHOT_N=' + $SnapPit + '|FRAGMENT_N=' + $FragPit

$BulletPrefix = '- ' + $CH_YUAN + $CH_XING + ' '
$LiveCit = @($LiveLines | Where-Object { $_.TrimStart().StartsWith($BulletPrefix) }).Count
$SnapCit = @($SnapLines | Where-Object { $_.TrimStart().StartsWith($BulletPrefix) }).Count
$FragCit = @($FragLines | Where-Object { $_.TrimStart().StartsWith($BulletPrefix) }).Count
'CITED_LINE_COUNT_SAME_ACROSS_SETS|EXPECT_N=' + ($SnapCit + $FragCit) + '|ACTUAL_N=' + $LiveCit + '|SNAPSHOT_N=' + $SnapCit + '|FRAGMENT_N=' + $FragCit

# per-title occurrence, must be exactly once; earlier pits 104/105/106/109/110/103 must still be exactly once
$WantNums = @('103', '104', '105', '106', '109', '110', '111', '112', '113')
$OkCount = 0
foreach ($OneNum in $WantNums) {
    $Prefix = '### ' + $CH_KENG + ' ' + $OneNum + $CH_COLON
    $Hit = @($LiveLines | Where-Object { $_.StartsWith($Prefix) }).Count
    'PIT_TITLE|' + $OneNum + '|OCCURRENCES=' + $Hit
    if ($Hit -eq 1) { $OkCount++ }
}
'PIT_TITLE_SET_ALL_NINE|EXPECT_N=' + $WantNums.Count + '|ACTUAL_N=' + $OkCount

# CITED lines claimed by this batch: 4 (pit 111) + 7 (pit 113) = 11
'FRAGMENT_CITED_EXPECT|EXPECT_N=11|ACTUAL_N=' + $FragCit

$AllOk = 'True'
if ($PrefixSame -ne 'True') { $AllOk = 'False' }
if ($TailSame -ne 'True') { $AllOk = 'False' }
if ($LivePit -ne ($SnapPit + $FragPit)) { $AllOk = 'False' }
if ($LiveCit -ne ($SnapCit + $FragCit)) { $AllOk = 'False' }
if ($OkCount -ne $WantNums.Count) { $AllOk = 'False' }
if ($FragCit -ne 11) { $AllOk = 'False' }
'APPEND_ONLY_VERDICT=' + $(if ($AllOk -eq 'True') { 'HOLDS' } else { 'BROKEN' })
'RESULT=' + $(if ($AllOk -eq 'True') { 'PASS' } else { 'FAIL' })
