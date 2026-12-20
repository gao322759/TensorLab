# append_meta_r20_r21.ps1  (ASCII only)
# Appends the two new rules to docs\review\2026-12-09-final-regate\META-RULES.md
# and proves reversibility by dropping exactly the appended bytes.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$mr = Join-Path $root 'docs\review\2026-12-09-final-regate\META-RULES.md'
$frag = Join-Path $PSScriptRoot '_meta-r20-r21.md'
$snap = Join-Path $PSScriptRoot '_meta-rules.PRE20'

function M([byte[]]$b) {
  return ([Security.Cryptography.SHA256]::Create().ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join ''
}
function Report([byte[]]$b, [string]$tag) {
  $lf = 0; $cr = 0; $bare = 0
  for ($i = 0; $i -lt $b.Length; $i++) {
    if ($b[$i] -eq 0x0A) { $lf++; if ($i -eq 0 -or $b[$i - 1] -ne 0x0D) { $bare++ } }
    elseif ($b[$i] -eq 0x0D) { $cr++ }
  }
  $h = M $b
  Write-Host ('{0}: BYTES={1} SHA256={2} LF={3} CR={4} BARE_LF={5} BOM={6} PREFIX8={7} SUFFIX8={8}' -f $tag, $b.Length, $h, $lf, $cr, $bare, ($b.Length -ge 3 -and $b[0] -eq 0xEF), $h.Substring(0, 8), $h.Substring(56))
}

$pre = [IO.File]::ReadAllBytes($mr)
Report $pre 'PRE'
[IO.File]::WriteAllBytes($snap, $pre)

$text = [IO.File]::ReadAllText($frag, [Text.Encoding]::UTF8)
$norm = ($text -replace "`r`n", "`n") -replace "`n", "`r`n"
$add = [Text.Encoding]::UTF8.GetBytes($norm)
$out = New-Object byte[] ($pre.Length + $add.Length)
[Array]::Copy($pre, 0, $out, 0, $pre.Length)
[Array]::Copy($add, 0, $out, $pre.Length, $add.Length)
[IO.File]::WriteAllBytes($mr, $out)

$post = [IO.File]::ReadAllBytes($mr)
Report $post 'POST'
'DELTA_BYTES={0} appended={1}' -f ($post.Length - $pre.Length), $add.Length
$trim = New-Object byte[] ($post.Length - $add.Length)
[Array]::Copy($post, 0, $trim, 0, $trim.Length)
$same = ($trim.Length - $pre.Length)
if ($same) { for ($i = 0; $i -lt $trim.Length; $i++) { if ($trim[$i] -ne $pre[$i]) { $same = $false; break } } }
'EQUALS_PRE={0}' -f $same
