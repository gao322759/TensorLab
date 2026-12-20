# xchk_show2.ps1 -- read-only dump of the runtime cells fb2/fb3/sh1 (NOT overwritten by xchk_run.ps1).
$raw = $PSScriptRoot
$names = @('fb2_ml.out.bin','fb2_ml.err.bin','fb3_ml.out.bin','fb3_ml.err.bin','sh1_ml.out.bin')
foreach ($n in $names) {
    $p = Join-Path $raw $n
    if (-not (Test-Path $p)) { 'MISSING|' + $n; continue }
    $b = [IO.File]::ReadAllBytes($p)
    $f = Get-Item $p
    'RD|' + $n + '|BYTES=' + $b.Length + '|SHA256=' + (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash + '|MTIME=' + $f.LastWriteTime.ToString('yyyy-MM-ddTHH:mm:ss.fffffff')
    $txt = [Text.Encoding]::UTF8.GetString($b)
    foreach ($ln in ($txt -split "`r`n|`n")) { if ($ln.Length -gt 0) { '  L|' + $ln } }
}
