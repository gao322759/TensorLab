# append_frag.ps1 (ASCII only)
# Usage: -Target <abs path> -Frag <abs path> -Eol <lf|crlf>
# Appends fragment bytes to target verbatim (with optional LF->CRLF conversion), records 7-tuple
# before/after and proves reversibility by cutting the appended tail.
param(
  [Parameter(Mandatory=$true)][string]$Target,
  [Parameter(Mandatory=$true)][string]$Frag,
  [ValidateSet('lf','crlf')][string]$Eol = 'lf'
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

$tb = [IO.File]::ReadAllBytes($Target)
$pre = Sev $tb
Write-Output ('TARGET PRE  BYTES={0} SHA={1} ({2}) LF={3} CR={4} BARE_LF={5} LONE_CR={6} BOM={7}' -f $pre.BYTES,$pre.SHA,$pre.SHORT,$pre.LF,$pre.CR,$pre.BARE,$pre.LONE,$pre.BOM)

$fb = [IO.File]::ReadAllBytes($Frag)
if ($Eol -eq 'crlf') {
    $ms = New-Object System.IO.MemoryStream
    for ($i = 0; $i -lt $fb.Length; $i++) {
        if ($fb[$i] -eq 0x0A -and ($i -eq 0 -or $fb[$i-1] -ne 0x0D)) { $ms.WriteByte(0x0D); $ms.WriteByte(0x0A) }
        else { $ms.WriteByte($fb[$i]) }
    }
    $fb = $ms.ToArray(); $ms.Dispose()
    Write-Output ('FRAG converted to CRLF, bytes={0}' -f $fb.Length)
} else {
    Write-Output ('FRAG verbatim, bytes={0}' -f $fb.Length)
}

$out = New-Object byte[] ($tb.Length + $fb.Length)
[Array]::Copy($tb, 0, $out, 0, $tb.Length)
[Array]::Copy($fb, 0, $out, $tb.Length, $fb.Length)
[IO.File]::WriteAllBytes($Target, $out)

$post = Sev ([IO.File]::ReadAllBytes($Target))
Write-Output ('TARGET POST BYTES={0} SHA={1} ({2}) LF={3} CR={4} BARE_LF={5} LONE_CR={6} BOM={7}' -f $post.BYTES,$post.SHA,$post.SHORT,$post.LF,$post.CR,$post.BARE,$post.LONE,$post.BOM)
Write-Output ('DELTA_BYTES={0}  EXPECTED={1}  EQUAL={2}' -f ($post.BYTES-$pre.BYTES), $fb.Length, (($post.BYTES-$pre.BYTES) -eq $fb.Length))

$cut = New-Object byte[] ($out.Length - $fb.Length)
[Array]::Copy($out, 0, $cut, 0, $cut.Length)
$rev = Sev $cut
Write-Output ('REVERT SHA={0}  EQUALS_PRE={1}' -f $rev.SHA, ($rev.SHA -eq $pre.SHA))
