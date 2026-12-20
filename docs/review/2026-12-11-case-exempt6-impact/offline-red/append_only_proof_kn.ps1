# R22-style independent byte comparison: prove "append-only" by reading bytes back.
# A = pre-pit103 backup (246,828 B / 24B1459B...), B = current kernel-notes.md (248,577 B / 763C7D1F...)
$ErrorActionPreference = 'Stop'
$OldPath = '.\docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance\kernel-notes.md.BASE-before-pit103.20261211-071038'
$NewPath = '.\docs\kernel-notes.md'
$Old = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $OldPath))
$New = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $NewPath))

function Get-ShaHex([byte[]]$Bytes) {
    $H = (New-Object Security.Cryptography.SHA256Managed).ComputeHash($Bytes)
    return (-join ($H | ForEach-Object { $_.ToString('x2') })).ToUpper()
}

'A_LEN=' + $Old.Length
'B_LEN=' + $New.Length
'A_SHA256=' + (Get-ShaHex $Old)
'B_SHA256=' + (Get-ShaHex $New)
'A_LF=' + (($Old | Where-Object { $_ -eq 10 }).Count)
'B_LF=' + (($New | Where-Object { $_ -eq 10 }).Count)

# --- prefix comparison (A vs first A.Length bytes of B)
$FirstDiff = -1
for ($Index = 0; $Index -lt $Old.Length; $Index++) {
    if ($Old[$Index] -ne $New[$Index]) { $FirstDiff = $Index; break }
}
'PREFIX_Same=' + ($FirstDiff -eq -1)
'PREFIX_FIRST_DIFF=' + $FirstDiff
'APPENDED_BYTES=' + ($New.Length - $Old.Length)

# --- tail: everything after A.Length, hashed on its own
$Tail = New-Object byte[] ($New.Length - $Old.Length)
[Array]::Copy($New, $Old.Length, $Tail, 0, $Tail.Length)
'TAIL_BYTES=' + $Tail.Length
'TAIL_SHA256=' + (Get-ShaHex $Tail)
'TAIL_FIRST_40_CHARS=' + ([Text.Encoding]::UTF8.GetString($Tail, 0, [Math]::Min(80, $Tail.Length)) -replace "`r?`n", '\n')

# --- split both files into LF-terminated line byte blobs (keep terminator)
function Get-LineBlobs([byte[]]$Bytes) {
    $List = New-Object System.Collections.ArrayList
    $Start = 0
    for ($Index = 0; $Index -lt $Bytes.Length; $Index++) {
        if ($Bytes[$Index] -eq 10) {
            $Len = $Index - $Start + 1
            $Chunk = New-Object byte[] $Len
            [Array]::Copy($Bytes, $Start, $Chunk, 0, $Len)
            [void]$List.Add($Chunk)
            $Start = $Index + 1
        }
    }
    if ($Start -lt $Bytes.Length) {
        $Len = $Bytes.Length - $Start
        $Chunk = New-Object byte[] $Len
        [Array]::Copy($Bytes, $Start, $Chunk, 0, $Len)
        [void]$List.Add($Chunk)
    }
    return $List
}
$OldLines = Get-LineBlobs $Old
$NewLines = Get-LineBlobs $New
'LINES_A=' + $OldLines.Count

# --- cited lines: pit98 (1429/1431/1435) and pit100 (1516/1518/1521/1524)
$Cited = @(1429, 1431, 1435, 1516, 1518, 1521, 1524)
$AllSame = $true
foreach ($LineNo in $Cited) {
    $OldBlob = $OldLines[$LineNo - 1]
    $NewBlob = $NewLines[$LineNo - 1]
    $Same = ($OldBlob.Length -eq $NewBlob.Length)
    if ($Same) {
        for ($Index = 0; $Index -lt $OldBlob.Length; $Index++) {
            if ($OldBlob[$Index] -ne $NewBlob[$Index]) { $Same = $false; break }
        }
    }
    if (-not $Same) { $AllSame = $false }
    $TextA = ([Text.Encoding]::UTF8.GetString($OldBlob)) -replace "`r?`n", ''
    $Take = [Math]::Min(60, $TextA.Length)
    'CITED|line=' + $LineNo + '|SAME=' + $Same + '|BYTES_A=' + $OldBlob.Length + '|BYTES_B=' + $NewBlob.Length + '|SHA_A=' + (Get-ShaHex $OldBlob).Substring(0, 16) + '|SHA_B=' + (Get-ShaHex $NewBlob).Substring(0, 16) + '|TEXT=' + $TextA.Substring(0, $Take)
}
'CITED_ALL_SAME=' + $AllSame

# --- whole-region comparison around each pit (context windows, byte-for-byte)
function Compare-Region([int]$From, [int]$To) {
    $OldBuf = New-Object System.Collections.Generic.List[byte]
    $NewBuf = New-Object System.Collections.Generic.List[byte]
    foreach ($LineNo in $From..$To) {
        $OldBuf.AddRange($OldLines[$LineNo - 1])
        $NewBuf.AddRange($NewLines[$LineNo - 1])
    }
    $Both = $OldBuf.ToArray(); $NewBoth = $NewBuf.ToArray()
    $Same = ($Both.Length -eq $NewBoth.Length)
    if ($Same) { for ($Index = 0; $Index -lt $Both.Length; $Index++) { if ($Both[$Index] -ne $NewBoth[$Index]) { $Same = $false; break } } }
    return "REGION|$From-$To|SAME=$Same|BYTES_A=$($Both.Length)|BYTES_B=$($NewBoth.Length)|SHA_A=$((Get-ShaHex $Both))|SHA_B=$((Get-ShaHex $NewBoth))"
}
Compare-Region 1425 1445
Compare-Region 1510 1530

# --- strong statement: line count difference must equal tail line count
'LINES_B_MINUS_A=' + ($NewLines.Count - $OldLines.Count)
'TAIL_LF=' + (($Tail | Where-Object { $_ -eq 10 }).Count)
