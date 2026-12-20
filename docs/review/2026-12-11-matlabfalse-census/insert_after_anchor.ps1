# insert_after_anchor.ps1 (ASCII only)
# R8-a: locate the ANCHOR line, require EXPECT_MATCHES==1, ABORT otherwise (no write).
# Insert is appended right after the anchor line, using CRLF joiner (gaps.md is a CRLF file).
param(
  [Parameter(Mandatory=$true)][string]$Target,
  [Parameter(Mandatory=$true)][string]$Patch
)
$ErrorActionPreference = 'Stop'

function Sev([byte[]]$b) {
    $h = ([Security.Cryptography.SHA256]::Create().ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join ''
    $lf = 0; $cr = 0; $bare = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($b[$i] -eq 0x0A) { $lf++; if (($i -eq 0) -or ($b[$i-1] -ne 0x0D)) { $bare++ } }
        elseif ($b[$i] -eq 0x0D) { $cr++ }
    }
    $bom = ($b.Length -ge 3) -and ($b[0] -eq 0xEF) -and ($b[1] -eq 0xBB) -and ($b[2] -eq 0xBF)
    return [pscustomobject]@{ BYTES=$b.Length; SHA=$h; SHORT=$h.Substring(0,8)+'...'+$h.Substring(56); LF=$lf; CR=$cr; BARE=$bare; LONE=$cr-($lf-$bare); BOM=$bom }
}

$enc = New-Object System.Text.UTF8Encoding($false)
$tbytes = [IO.File]::ReadAllBytes($Target)
$pre = Sev $tbytes
Write-Output ('TARGET PRE  BYTES={0} SHA={1} ({2}) LF={3} CR={4} BARE_LF={5} LONE_CR={6} BOM={7}' -f $pre.BYTES,$pre.SHA,$pre.SHORT,$pre.LF,$pre.CR,$pre.BARE,$pre.LONE,$pre.BOM)

$txt = $enc.GetString($tbytes)
$ptxt = $enc.GetString([IO.File]::ReadAllBytes($Patch))
$parts = $ptxt -split '@@INSERT@@'
if ($parts.Count -ne 2) { Write-Output 'ABORT: patch file must have exactly one @@INSERT@@ marker'; exit 2 }
$anchor = $parts[0].TrimEnd("`r", "`n")
$insert = $parts[1].TrimEnd("`r", "`n")
# normalize the insert block to CRLF (target file is CRLF; LF-only insert would create BARE_LF)
$insert = ($insert -replace "`r`n", "`n") -replace "`n", "`r`n"

# R8-a: anchor must be a WHOLE line and match exactly once
$EXPECT_MATCHES = 1
$ACTUAL_MATCHES = ([regex]::Matches($txt, [regex]::Escape($anchor))).Count
Write-Output ('ANCHOR EXPECT_MATCHES={0}  ACTUAL_MATCHES={1}  EQUAL={2}' -f $EXPECT_MATCHES, $ACTUAL_MATCHES, ($EXPECT_MATCHES -eq $ACTUAL_MATCHES))
if ($ACTUAL_MATCHES -ne $EXPECT_MATCHES) { Write-Output 'ABORT: anchor not unique, nothing written'; exit 2 }

$idx = $txt.IndexOf($anchor)
$anchorEnd = $idx + $anchor.Length
# verify the anchor sits on a whole line: next chars are CRLF (or EOF)
$tail = $txt.Substring($anchorEnd, [Math]::Min(4, $txt.Length - $anchorEnd))
if (-not ($tail.StartsWith("`r`n") -or $tail.Length -eq 0)) { Write-Output ('ABORT: anchor is not a whole line, following bytes=' + [BitConverter]::ToString($enc.GetBytes($tail))); exit 2 }

$new = $txt.Substring(0, $anchorEnd) + "`r`n" + $insert + $txt.Substring($anchorEnd)
$nb = $enc.GetBytes($new)
[IO.File]::WriteAllBytes($Target, $nb)

$post = Sev $nb
Write-Output ('TARGET POST BYTES={0} SHA={1} ({2}) LF={3} CR={4} BARE_LF={5} LONE_CR={6} BOM={7}' -f $post.BYTES,$post.SHA,$post.SHORT,$post.LF,$post.CR,$post.BARE,$post.LONE,$post.BOM)
Write-Output ('DELTA_BYTES={0}' -f ($post.BYTES-$pre.BYTES))
Write-Output ('LONE_CR post (must be 0) = {0}' -f $post.LONE)

# reversibility: remove the inserted block, compare sha with pre
$back = ([IO.File]::ReadAllBytes($Target) | ForEach-Object { $_ }) 
$backTxt = $enc.GetString([IO.File]::ReadAllBytes($Target))
$block = "`r`n" + $insert
$backTxt2 = $backTxt.Remove($backTxt.IndexOf($block), $block.Length)
$revSha = ([Security.Cryptography.SHA256]::Create().ComputeHash($enc.GetBytes($backTxt2)) | ForEach-Object { $_.ToString('X2') }) -join ''
Write-Output ('REVERT SHA={0}  EQUALS_PRE={1}' -f $revSha, ($revSha -eq $pre.SHA))
