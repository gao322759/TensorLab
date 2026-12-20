# append_gates_semantics.ps1 (ASCII only) - appends a prepared UTF-8 fragment to gates-semantics.md
# Verbatim append: bytes of fragment are appended as-is (LF preserved), target pre-state recorded.
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$target = Join-Path $repo 'docs\testing\gates-semantics.md'
$frag = Join-Path $PSScriptRoot '_append-gates-semantics-18.md'

function Sev($p) {
    $b = [IO.File]::ReadAllBytes($p)
    $h = ([Security.Cryptography.SHA256]::Create().ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join ''
    $lf = 0; $cr = 0; $bare = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($b[$i] -eq 0x0A) { $lf++; if (($i -eq 0) -or ($b[$i-1] -ne 0x0D)) { $bare++ } }
        elseif ($b[$i] -eq 0x0D) { $cr++ }
    }
    $bom = ($b.Length -ge 3) -and ($b[0] -eq 0xEF) -and ($b[1] -eq 0xBB) -and ($b[2] -eq 0xBF)
    return [pscustomobject]@{ BYTES=$b.Length; SHA=$h; SHORT=$h.Substring(0,8)+'...'+$h.Substring(56); LF=$lf; CR=$cr; BARE=$bare; LONE=$cr-($lf-$bare); BOM=$bom }
}

$pre = Sev $target
Write-Output ('PRE  BYTES={0} SHA={1} ({2}) LF={3} CR={4} BARE_LF={5} LONE_CR={6} BOM={7}' -f $pre.BYTES,$pre.SHA,$pre.SHORT,$pre.LF,$pre.CR,$pre.BARE,$pre.LONE,$pre.BOM)

# backup pre-image next to the fragment
Copy-Item $target (Join-Path $PSScriptRoot 'gates-semantics.md.PRE') -Force

$fb = [IO.File]::ReadAllBytes($frag)
$fbom = ($fb.Length -ge 3) -and ($fb[0] -eq 0xEF) -and ($fb[1] -eq 0xBB) -and ($fb[2] -eq 0xBF)
Write-Output ('FRAG BYTES={0} BOM={1}' -f $fb.Length, $fbom)

$tb = [IO.File]::ReadAllBytes($target)
$enc = New-Object System.Text.UTF8Encoding($false)   # no BOM
$ms = New-Object System.IO.MemoryStream
$ms.Write($tb, 0, $tb.Length)
$ms.Write($fb, 0, $fb.Length)
[IO.File]::WriteAllBytes($target, $ms.ToArray())
$ms.Dispose()
Write-Output 'APPENDED'

$post = Sev $target
Write-Output ('POST BYTES={0} SHA={1} ({2}) LF={3} CR={4} BARE_LF={5} LONE_CR={6} BOM={7}' -f $post.BYTES,$post.SHA,$post.SHORT,$post.LF,$post.CR,$post.BARE,$post.LONE,$post.BOM)
Write-Output ('DELTA_BYTES={0} (expect frag bytes)  EQUAL={1}' -f ($post.BYTES-$pre.BYTES), (($post.BYTES-$pre.BYTES) -eq $fb.Length))

# reversibility: drop the appended tail and compare with pre-image
$rb = [IO.File]::ReadAllBytes($target)
$cut = New-Object byte[] ($rb.Length - $fb.Length)
[Array]::Copy($rb, 0, $cut, 0, $cut.Length)
$h = ([Security.Cryptography.SHA256]::Create().ComputeHash($cut) | ForEach-Object { $_.ToString('X2') }) -join ''
Write-Output ('REVERT SHA={0}  EQUALS_PRE={1}' -f $h, ($h -eq $pre.SHA))
