# r13_meta_one.ps1 -- seven-element ledger for ONE file (path is a parameter, script stays ASCII-only).
param([Parameter(Mandatory=$true)][string]$Path)
if (-not (Test-Path $Path)) { 'MISSING|' + $Path; exit 3 }
$f = Get-Item $Path
$b = [IO.File]::ReadAllBytes($Path)
$lf = 0
$cr = 0
foreach ($x in $b) {
    if ($x -eq 10) { $lf = $lf + 1 }
    if ($x -eq 13) { $cr = $cr + 1 }
}
$bom = 0
if ($b.Length -ge 3 -and $b[0] -eq 239 -and $b[1] -eq 187 -and $b[2] -eq 191) { $bom = 1 }
'ONE|' + $f.Name + '|BYTES=' + $b.Length + '|SHA256=' + (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash + '|LF=' + $lf + '|CR=' + $cr + '|BOM=' + $bom + '|MTIME=' + $f.LastWriteTime.ToString('yyyy-MM-ddTHH:mm:ss.fffffff')
