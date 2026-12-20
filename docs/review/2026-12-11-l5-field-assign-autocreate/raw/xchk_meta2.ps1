# xchk_meta2.ps1 -- seven-element ledger for the parent review dir (where my report lives).
$dir = Split-Path $PSScriptRoot -Parent
$files = Get-ChildItem -LiteralPath $dir -File | Sort-Object Name
foreach ($f in $files) {
    $sha = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    $b = [IO.File]::ReadAllBytes($f.FullName)
    $lf = 0
    $cr = 0
    foreach ($x in $b) {
        if ($x -eq 10) { $lf = $lf + 1 }
        if ($x -eq 13) { $cr = $cr + 1 }
    }
    $bom = 0
    if ($b.Length -ge 3 -and $b[0] -eq 239 -and $b[1] -eq 187 -and $b[2] -eq 191) { $bom = 1 }
    'P|' + $f.Name + '|BYTES=' + $f.Length + '|SHA256=' + $sha + '|LF=' + $lf + '|CR=' + $cr + '|BOM=' + $bom + '|MTIME=' + $f.LastWriteTime.ToString('yyyy-MM-ddTHH:mm:ss.fffffff')
}
