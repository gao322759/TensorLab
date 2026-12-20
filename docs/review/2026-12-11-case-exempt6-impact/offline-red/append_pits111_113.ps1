# Append pit 111/112/113 to kernel-notes.md (append-only, one PRE snapshot, one triple set).
# ASCII-only script: all CJK is built from code points (pit 100 avoidance).
$ErrorActionPreference = 'Stop'

$CH_RUAN = [char]0x8F6F
$CH_JIAN = [char]0x4EF6
$CH_KAI  = [char]0x5F00
$CH_FA   = [char]0x53D1
$CH_KENG = [char]0x5751
$CH_COLON = [char]0xFF1A
$CH_YUAN = [char]0x539F
$CH_XING = [char]0x884C

$ProjRoot = 'F:\' + $CH_RUAN + $CH_JIAN + $CH_KAI + $CH_FA + '\TensorLab'
$KnPath = $ProjRoot + '\docs\kernel-notes.md'
$ProvDir = $ProjRoot + '\docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance'
$FragPath = $ProjRoot + '\docs\review\2026-12-11-case-exempt6-impact\offline-red\_pit111-113-append.txt'

function Get-SharedBytes([string]$Path) {
    $Stream = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    try {
        $Mem = New-Object IO.MemoryStream
        $Stream.CopyTo($Mem)
        [byte[]]$Out = $Mem.ToArray()
        $Mem.Dispose()
        return $Out
    } finally { $Stream.Dispose() }
}

function Get-ShaHex([byte[]]$Bytes) {
    $Sha = [Security.Cryptography.SHA256]::Create()
    try { return (-join ($Sha.ComputeHash([byte[]]$Bytes) | ForEach-Object { $_.ToString('x2') })).ToUpper() } finally { $Sha.Dispose() }
}

function Get-LineStats([byte[]]$Bytes) {
    $Lf = 0; $Cr = 0; for ($i = 0; $i -lt $Bytes.Length; $i++) { if ($Bytes[$i] -eq 10) { $Lf++ }; if ($Bytes[$i] -eq 13) { $Cr++ } }
    return 'BYTES=' + $Bytes.Length + '|LF=' + $Lf + '|CR=' + $Cr + '|SHA256=' + (Get-ShaHex $Bytes)
}

$RE_PIT = '(?m)^### ' + $CH_KENG + ' \d{3}'
$RE_CITED = '(?m)^\s*- ' + $CH_YUAN + $CH_XING + ' \d+'

$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$SnapFinal = $ProvDir + '\kernel-notes.md.BASE-before-pit111-113.' + $Stamp

# ---- PRE ----
[byte[]]$Pre = Get-SharedBytes $KnPath
$PreMtime = (Get-Item -LiteralPath $KnPath).LastWriteTime
'PRE|' + (Get-LineStats $Pre)
'PRE|MTIME=' + $PreMtime.ToString('yyyy-MM-dd HH:mm:ss.fff')

# ---- snapshot, four-step (temp -> self check -> touch mtime -> rename) ----
$SnapTmp = $SnapFinal + '.tmp'
[IO.File]::WriteAllBytes($SnapTmp, [byte[]]$Pre)
[byte[]]$SnapCheck = [IO.File]::ReadAllBytes($SnapTmp)
if ($SnapCheck.Length -ne $Pre.Length) { throw 'ABORT_SNAPSHOT_LEN' }
if ((Get-ShaHex $SnapCheck) -ne (Get-ShaHex $Pre)) { throw 'ABORT_SNAPSHOT_SHA' }
(Get-Item -LiteralPath $SnapTmp).LastWriteTime = Get-Date
Move-Item -LiteralPath $SnapTmp -Destination $SnapFinal -Force
'SNAPSHOT|' + $SnapFinal
'SNAPSHOT|' + (Get-LineStats ([IO.File]::ReadAllBytes($SnapFinal)))
if ((Get-Item -LiteralPath $KnPath).LastWriteTime -ne $PreMtime) { throw 'ABORT_PRE_MTIME_CHANGED' }

# ---- fragment ----
[byte[]]$Frag = Get-SharedBytes $FragPath
'FRAG|' + (Get-LineStats $Frag)
$FragText = [Text.Encoding]::UTF8.GetString($Frag)
if (-not $FragText.StartsWith("`n")) { throw 'ABORT_FRAG_NOT_NEWLINE_PREFIXED' }

# ---- compose (pure append) ----
[byte[]]$New = New-Object byte[] ($Pre.Length + $Frag.Length)
[Array]::Copy($Pre, 0, $New, 0, $Pre.Length)
[Array]::Copy($Frag, 0, $New, $Pre.Length, $Frag.Length)
'POST_EXPECT|BYTES=' + $New.Length + '|SHA256=' + (Get-ShaHex $New)

# ---- write via temp then rename ----
$KnTmp = $KnPath + '.wtmp'
[IO.File]::WriteAllBytes($KnTmp, [byte[]]$New)
[byte[]]$TmpCheck = [IO.File]::ReadAllBytes($KnTmp)
'TMP_READBACK|Same_as_COMPOSED=' + ([bool](($TmpCheck.Length -eq $New.Length) -and ((Get-ShaHex $TmpCheck) -eq (Get-ShaHex $New))))
if ((Get-ShaHex $TmpCheck) -ne (Get-ShaHex $New)) { Remove-Item -LiteralPath $KnTmp -Force; throw 'ABORT_TMP_READBACK' }
Move-Item -LiteralPath $KnTmp -Destination $KnPath -Force

# ---- live readback ----
[byte[]]$Live = Get-SharedBytes $KnPath
$LiveMtime = (Get-Item -LiteralPath $KnPath).LastWriteTime
'POST|' + (Get-LineStats $Live)
if ($Live.Length -ne $New.Length) { throw 'ABORT_LIVE_LEN' }
if ((Get-ShaHex $Live) -ne (Get-ShaHex $New)) { throw 'ABORT_LIVE_SHA' }
if ($LiveMtime -le $PreMtime) { throw 'ABORT_MTIME_NOT_ADVANCED' }
'MTIME_ADVANCED=' + ([bool]($LiveMtime -gt $PreMtime)) + '|PRE=' + $PreMtime.ToString('HH:mm:ss.fff') + '|POST=' + $LiveMtime.ToString('HH:mm:ss.fff')

# prefix equality (bytes) : Live[0..Pre.Length-1] == Pre
$PrefixSame = $true; $FirstDiff = -1
for ($i = 0; $i -lt $Pre.Length; $i++) { if ($Live[$i] -ne $Pre[$i]) { $PrefixSame = $false; $FirstDiff = $i; break } }
'PREFIX_BYTES_EQUAL_TO_PRE|Same=' + $PrefixSame + '|PRE_LEN=' + $Pre.Length + '|FIRST_DIFF=' + $FirstDiff
if (-not $PrefixSame) { throw 'ABORT_NOT_APPEND_ONLY' }

# tail equality (bytes) : Live[Pre.Length..] == Frag
[byte[]]$Tail = New-Object byte[] ($Live.Length - $Pre.Length)
[Array]::Copy($Live, $Pre.Length, $Tail, 0, $Tail.Length)
$TailSame = $true; $TailFirstDiff = -1
for ($i = 0; $i -lt $Frag.Length; $i++) { if ($Tail[$i] -ne $Frag[$i]) { $TailSame = $false; $TailFirstDiff = $i; break } }
'TAIL_BYTES_EQUAL_TO_FRAGMENT|Same=' + $TailSame + '|FRAG_BYTES=' + $Frag.Length + '|TAIL_BYTES=' + $Tail.Length + '|FIRST_DIFF=' + $TailFirstDiff + '|TAIL_SHA256=' + (Get-ShaHex $Tail)
if (-not $TailSame) { throw 'ABORT_TAIL_NOT_FRAGMENT' }
'APPENDED_BYTES=' + ($Live.Length - $Pre.Length)

# ---- counts, denominators from the SAME collections ----
$LiveText = [Text.Encoding]::UTF8.GetString($Live)
$PreText = [Text.Encoding]::UTF8.GetString($Pre)
$PitPre = [regex]::Matches($PreText, $RE_PIT).Count
$PitFrag = [regex]::Matches($FragText, $RE_PIT).Count
$PitLive = [regex]::Matches($LiveText, $RE_PIT).Count
'PIT_HEADING_COUNT_SAME_ACROSS_SETS|EXPECT_N=' + ($PitPre + $PitFrag) + '|ACTUAL_N=' + $PitLive + '|PRE_N=' + $PitPre + '|FRAG_N=' + $PitFrag
if ($PitLive -ne ($PitPre + $PitFrag)) { throw 'ABORT_PIT_COUNT' }
if ($PitFrag -lt 1) { throw 'ABORT_FRAG_PIT_ZERO' }

$CitPre = [regex]::Matches($PreText, $RE_CITED).Count
$CitFrag = [regex]::Matches($FragText, $RE_CITED).Count
$CitLive = [regex]::Matches($LiveText, $RE_CITED).Count
'CITED_LINE_COUNT_SAME_ACROSS_SETS|EXPECT_N=' + ($CitPre + $CitFrag) + '|ACTUAL_N=' + $CitLive + '|PRE_N=' + $CitPre + '|FRAG_N=' + $CitFrag
if ($CitLive -ne ($CitPre + $CitFrag)) { throw 'ABORT_CITED_COUNT' }
if ($CitFrag -lt 1) { throw 'ABORT_FRAG_CITED_ZERO' }

$WantNumbers = @('111', '112', '113')
$TitleHits = 0
foreach ($OneNum in $WantNumbers) {
    $OneTitle = '### ' + $CH_KENG + ' ' + $OneNum + $CH_COLON
    $Hit = @($LiveText -split "`n" | Where-Object { $_.StartsWith($OneTitle) }).Count
    'PIT_TITLE|' + $OneNum + '|OCCURRENCES=' + $Hit
    if ($Hit -eq 1) { $TitleHits += 1 }
}
'PIT_TITLE_SET|EXPECT_N=' + $WantNumbers.Count + '|ACTUAL_N=' + $TitleHits
if ($TitleHits -ne $WantNumbers.Count) { throw 'ABORT_TITLE_MISSING' }

# self-metric guard: the fragment must not carry kernel-notes own bytes/sha
$PostSha = Get-ShaHex $Live
$SelfShaHits = ([regex]::Matches($FragText, [regex]::Escape($PostSha))).Count
$SelfBytesHits = ([regex]::Matches($FragText, [regex]::Escape(([string]$Live.Length)))).Count
'SELF_METRIC_GUARD|SHA_HITS=' + $SelfShaHits + '|BYTES_HITS=' + $SelfBytesHits
if ($SelfShaHits -ne 0 -or $SelfBytesHits -ne 0) { throw 'ABORT_SELF_METRIC_IN_FRAGMENT' }

'ARTIFACTS|SNAPSHOT=' + $SnapFinal
'ARTIFACTS|FRAGMENT=' + $FragPath
'ARTIFACTS|SCRIPT=' + $PSCommandPath
'ARTIFACTS|OUTPUT=F:\tl_tmp\r12\pit111-113-append.out.txt'
'RESULT=PASS'
