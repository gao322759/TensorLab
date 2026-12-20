# ASCII-only. O1: record lastwarn.m identity, then rename to lastwarn.m.disabled (same dir, content untouched).
$unit = $PSScriptRoot
$p1 = Split-Path $unit -Parent
$p2 = Split-Path $p1 -Parent
$repo = Split-Path $p2 -Parent
$src = Join-Path $repo 'toolbox\ml_lang_lastwarn\lastwarn.m'
$dst = $src + '.disabled'
$rec = Join-Path $unit 'lastwarn-m-before-rename.txt'

function Triple([string]$p) {
    $b = [System.IO.File]::ReadAllBytes($p)
    $lf = 0
    $cr = 0
    foreach ($x in $b) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
    $sha = (Get-FileHash -Path $p -Algorithm SHA256).Hash
    $mt = (Get-Item $p).LastWriteTimeUtc.ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ')
    return @{ Bytes = $b.Length; LF = $lf; CR = $cr; SHA = $sha; MT = $mt }
}

if (-not (Test-Path -LiteralPath $src)) { 'ERROR_SRC_MISSING=' + $src; exit 2 }
$pre = Triple $src
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('KIND|lastwarn-m-before-rename')
$lines.Add('PRE_PATH|' + $src)
$lines.Add('PRE_BYTES|' + $pre.Bytes)
$lines.Add('PRE_LF|' + $pre.LF)
$lines.Add('PRE_CR|' + $pre.CR)
$lines.Add('PRE_SHA|' + $pre.SHA)
$lines.Add('PRE_MTIME_UTC|' + $pre.MT)

Move-Item -LiteralPath $src -Destination $dst

$post = Triple $dst
$lines.Add('POST_PATH|' + $dst)
$lines.Add('POST_BYTES|' + $post.Bytes)
$lines.Add('POST_LF|' + $post.LF)
$lines.Add('POST_CR|' + $post.CR)
$lines.Add('POST_SHA|' + $post.SHA)
$lines.Add('POST_MTIME_UTC|' + $post.MT)
$lines.Add('OLD_PATH_EXISTS_AFTER|' + (Test-Path -LiteralPath $src))
$lines.Add('CONTENT_IDENTICAL|' + (($pre.SHA -eq $post.SHA) -and ($pre.Bytes -eq $post.Bytes)))
[System.IO.File]::WriteAllText($rec, (($lines -join "`r`n") + "`r`n"))

$lines | ForEach-Object { $_ }
