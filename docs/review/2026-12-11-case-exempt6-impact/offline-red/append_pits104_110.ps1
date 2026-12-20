# One-shot append of pits 104/105/106/109/110 + annexes to pit 100 / pit 98.
# Rules baked in:
#   W1 PRE snapshot 4-step: temp -> self-check(Same) -> refresh mtime -> rename. Any step fails => ABORT.
#   W2 Append-only: open with FileMode::Append; afterwards assert prefix bytes identical (Same + FIRST_DIFF=-1).
#   W3 No self metrics of kernel-notes inside the appended text (checked: fragment must not contain its own triple).
#   W4 R17: every count printed as EXPECT_N / ACTUAL_N with two independent derivations.
$ErrorActionPreference = 'Stop'

# CJK literals are built from code points so this script stays pure ASCII (pit 100).
$CH_KENG = [string][char]0x5751          # U+5751
$CH_COLON = [string][char]0xFF1A         # U+FF1A fullwidth colon
$CH_FUZHU = [string][char]0x9644 + [string][char]0x6CE8   # U+9644 U+6CE8
$CH_YUANXING = [string][char]0x539F + [string][char]0x884C # U+539F U+884C
$RE_PIT = '^### ' + $CH_KENG + ' 1\d\d' + $CH_COLON
$RE_ANNEX = '^### ' + $CH_KENG + ' (100|98) ' + $CH_FUZHU
$RE_CITED = '^  - ' + $CH_YUANXING + ' \d+' + $CH_COLON
$PFX_PIT = '### ' + $CH_KENG + ' 1'
$PFX_ANNEX_A = '### ' + $CH_KENG + ' 100 ' + $CH_FUZHU
$PFX_ANNEX_B = '### ' + $CH_KENG + ' 98 ' + $CH_FUZHU
$PFX_CITED = '  - ' + $CH_YUANXING + ' '

$Target = (Resolve-Path -LiteralPath '.\docs\kernel-notes.md').Path
$FragPath = (Resolve-Path -LiteralPath '.\docs\review\2026-12-11-case-exempt6-impact\offline-red\_pit104-110-append.v2.txt').Path
$ProvDir = '.\docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance'
$Stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
$SnapFinal = Join-Path $ProvDir ("kernel-notes.md.BASE-before-pit104-110.$Stamp")
$SnapTemp = $SnapFinal + '.part'

function Get-ShaHex([byte[]]$Bytes) {
    if ($Bytes.Length -eq 0) { throw 'SHA_EMPTY_INPUT' }
    $H = (New-Object Security.Cryptography.SHA256Managed).ComputeHash($Bytes)
    return (-join ($H | ForEach-Object { $_.ToString('x2') })).ToUpper()
}
function Test-BytesEqual([byte[]]$A, [byte[]]$B) {
    if ($A.Length -ne $B.Length) { return $false }
    for ($Index = 0; $Index -lt $A.Length; $Index++) { if ($A[$Index] -ne $B[$Index]) { return $false } }
    return $true
}
function Get-FirstDiff([byte[]]$A, [byte[]]$B) {
    $Limit = [Math]::Min($A.Length, $B.Length)
    for ($Index = 0; $Index -lt $Limit; $Index++) { if ($A[$Index] -ne $B[$Index]) { return $Index } }
    if ($A.Length -ne $B.Length) { return $Limit }
    return -1
}
function Get-LineStats([byte[]]$Bytes) {
    $Lf = 0; $Cr = 0; $Bare = 0
    for ($Index = 0; $Index -lt $Bytes.Length; $Index++) {
        if ($Bytes[$Index] -eq 10) { $Lf++; if ($Index -eq 0 -or $Bytes[$Index - 1] -ne 13) { $Bare++ } }
        if ($Bytes[$Index] -eq 13) { $Cr++ }
    }
    return "LF=$Lf CR=$Cr BARE_LF=$Bare"
}

# ---------- 0. fragment self assertions (R17, two independent derivations)
[byte[]]$FragBytes = [IO.File]::ReadAllBytes($FragPath)
$FragText = [Text.Encoding]::UTF8.GetString($FragBytes)
$FragLines = $FragText -split "`n"
'FRAG_BYTES=' + $FragBytes.Length
'FRAG_SHA256=' + (Get-ShaHex $FragBytes)
'FRAG_LINESTATS=' + (Get-LineStats $FragBytes)

$PitNumbers = @('104', '105', '106', '109', '110')
$PitTitles = $PitNumbers | ForEach-Object { '### ' + $CH_KENG + ' ' + $_ + $CH_COLON }
$NewA = [regex]::Matches($FragText, ('(?m)' + $RE_PIT)).Count
# second, independent derivation: each expected title must occur exactly once (exact full-line prefix match)
$NewB = 0
foreach ($OneTitle in $PitTitles) {
    $Hit = @($FragLines | Where-Object { $_.StartsWith($OneTitle) }).Count
    'PIT_TITLE|' + $OneTitle.Substring(4, 3) + '|OCCURRENCES=' + $Hit
    if ($Hit -eq 1) { $NewB += 1 }
}
'NEW_SECTIONS|EXPECT_N=5|ACTUAL_N_regex=' + $NewA + '|ACTUAL_N_prefix=' + $NewB
if ($NewA -ne 5 -or $NewB -ne 5) { throw "ABORT_NEW_SECTIONS EXPECT=5 GOT_A=$NewA GOT_B=$NewB" }

$AnnA = [regex]::Matches($FragText, ('(?m)' + $RE_ANNEX)).Count
$AnnB = @($FragLines | Where-Object { $_.StartsWith($PFX_ANNEX_A) -or $_.StartsWith($PFX_ANNEX_B) }).Count
'ANNEXES|EXPECT_N=2|ACTUAL_N_regex=' + $AnnA + '|ACTUAL_N_prefix=' + $AnnB
if ($AnnA -ne 2 -or $AnnB -ne 2) { throw "ABORT_ANNEXES EXPECT=2 GOT_A=$AnnA GOT_B=$AnnB" }

$CitA = [regex]::Matches($FragText, ('(?m)' + $RE_CITED)).Count
$CitB = @($FragLines | Where-Object { $_.StartsWith($PFX_CITED) }).Count
'CITED_LINES|EXPECT_N=7|ACTUAL_N_regex=' + $CitA + '|ACTUAL_N_prefix=' + $CitB
if ($CitA -ne 7 -or $CitB -ne 7) { throw "ABORT_CITED EXPECT=7 GOT_A=$CitA GOT_B=$CitB" }

# W3 guard: fragment must NOT contain a self triple of the target file
if ($FragText -match '763C7D1F|248577|248,577|24B1459B|246828|246,828') { throw 'ABORT_SELF_METRIC_IN_FRAGMENT' }
'SELF_METRIC_GUARD=OK'

# ---------- 1. pre-state assertions
[byte[]]$Before = [IO.File]::ReadAllBytes($Target)
$BeforeSha = Get-ShaHex $Before
$BeforeMtime = (Get-Item -LiteralPath $Target).LastWriteTime
'PRE|BYTES=' + $Before.Length + '|SHA256=' + $BeforeSha + '|MTIME=' + $BeforeMtime.ToString('yyyy-MM-dd HH:mm:ss.fff')
'PRE_EXPECT_BYTES=248577|ACTUAL_N=' + $Before.Length
'PRE_EXPECT_SHA256=763C7D1F287D9508AF3F49993AD51DD4FE6AF24AF51738E44B0A734E8DBB1CCE|ACTUAL_N=' + $BeforeSha
if ($Before.Length -ne 248577) { throw 'ABORT_PRE_BYTES' }
if ($BeforeSha -ne '763C7D1F287D9508AF3F49993AD51DD4FE6AF24AF51738E44B0A734E8DBB1CCE') { throw 'ABORT_PRE_SHA' }

# ---------- 2. PRE snapshot, 4 steps
[IO.File]::WriteAllBytes($SnapTemp, $Before)
[byte[]]$SnapBack = [IO.File]::ReadAllBytes($SnapTemp)
'SNAPSHOT_STEP2_Same=' + (Test-BytesEqual $Before $SnapBack) + ' FIRST_DIFF=' + (Get-FirstDiff $Before $SnapBack)
if (-not (Test-BytesEqual $Before $SnapBack)) { throw 'ABORT_SNAPSHOT_SELFCHECK' }
if ((Get-ShaHex $SnapBack) -ne $BeforeSha) { throw 'ABORT_SNAPSHOT_SHA' }
(Get-Item -LiteralPath $SnapTemp).LastWriteTime = (Get-Date)
Move-Item -LiteralPath $SnapTemp -Destination $SnapFinal -Force
if (-not (Test-Path -LiteralPath $SnapFinal)) { throw 'ABORT_SNAPSHOT_RENAME' }
[byte[]]$SnapFinalBytes = [IO.File]::ReadAllBytes($SnapFinal)
'SNAPSHOT_FINAL|NAME=' + (Split-Path $SnapFinal -Leaf) + '|BYTES=' + $SnapFinalBytes.Length + '|SHA256=' + (Get-ShaHex $SnapFinalBytes) + '|Same_as_PRE=' + (Test-BytesEqual $Before $SnapFinalBytes)
if (-not (Test-BytesEqual $Before $SnapFinalBytes)) { throw 'ABORT_SNAPSHOT_FINAL_BYTES' }

# ---------- 3. append (W2)
$Stream = [IO.File]::Open($Target, [IO.FileMode]::Append, [IO.FileAccess]::Write, [IO.FileShare]::Read)
try { $Stream.Write($FragBytes, 0, $FragBytes.Length); $Stream.Flush() } finally { $Stream.Dispose() }

# ---------- 4. read back
[byte[]]$After = [IO.File]::ReadAllBytes($Target)
$AfterSha = Get-ShaHex $After
$AfterMtime = (Get-Item -LiteralPath $Target).LastWriteTime
'POST|BYTES=' + $After.Length + '|SHA256=' + $AfterSha + '|MTIME=' + $AfterMtime.ToString('yyyy-MM-dd HH:mm:ss.fff') + '|' + (Get-LineStats $After)
'POST_EXPECT_BYTES=' + ($Before.Length + $FragBytes.Length) + '|ACTUAL_N=' + $After.Length
if ($After.Length -ne ($Before.Length + $FragBytes.Length)) { throw 'ABORT_POST_LEN' }

# prefix check: first Before.Length bytes of After must equal Before
$Prefix = New-Object byte[] $Before.Length
[Array]::Copy($After, 0, $Prefix, 0, $Before.Length)
'APPEND_ONLY|Same=' + (Test-BytesEqual $Before $Prefix) + '|FIRST_DIFF=' + (Get-FirstDiff $Before $Prefix) + '|APPENDED=' + ($After.Length - $Before.Length)
if (-not (Test-BytesEqual $Before $Prefix)) { throw 'ABORT_NOT_APPEND_ONLY' }

$TailBytes = New-Object byte[] ($After.Length - $Before.Length)
[Array]::Copy($After, $Before.Length, $TailBytes, 0, $TailBytes.Length)
'TAIL|BYTES=' + $TailBytes.Length + '|SHA256=' + (Get-ShaHex $TailBytes) + '|Same_as_FRAGMENT=' + (Test-BytesEqual $FragBytes $TailBytes)
if (-not (Test-BytesEqual $FragBytes $TailBytes)) { throw 'ABORT_TAIL_MISMATCH' }

'MTIME_ADVANCED=' + ($AfterMtime -gt ([datetime]'2026-12-11 07:10:48.301'))
if ($AfterMtime -le ([datetime]'2026-12-11 07:10:48.301')) { throw 'ABORT_MTIME_NOT_ADVANCED' }

# re-read appended section headings from the live file (proof the text landed, not just bytes)
$LiveText = [Text.Encoding]::UTF8.GetString($After)
$Live1 = [regex]::Matches($LiveText, ('(?m)' + $RE_PIT)).Count
$Live2 = [regex]::Matches($LiveText, ('(?m)' + $RE_ANNEX)).Count
$Live3 = [regex]::Matches($LiveText, ('(?m)' + $RE_CITED)).Count
'LIVE_HEADINGS|PIT_1xx=' + $Live1 + '|ANNEX=' + $Live2 + '|CITED=' + $Live3
'READBACK_SAME_AS_WRITTEN=' + ($Live1 -eq $NewA -and $Live2 -eq $AnnA -and $Live3 -eq $CitA)
if (-not ($Live1 -eq $NewA -and $Live2 -eq $AnnA -and $Live3 -eq $CitA)) { throw 'ABORT_LIVE_READBACK' }

'ARTIFACTS|SNAPSHOT=' + $SnapFinal
'ARTIFACTS|FRAGMENT=' + $FragPath
'ARTIFACTS|SCRIPT=' + $PSCommandPath
'ARTIFACTS|OUTPUT=F:\tl_tmp\r12\pit104-110-append.out.txt'
'RESULT=PASS'
