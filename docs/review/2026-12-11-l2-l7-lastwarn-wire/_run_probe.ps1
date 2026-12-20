param([string]$Script)
# ASCII-only body; all CJK paths are resolved at runtime via $PSScriptRoot.
$unit = $PSScriptRoot
$exe  = Join-Path (Split-Path $unit -Parent) '2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe'
$base = [System.IO.Path]::GetFileNameWithoutExtension($Script)
$out  = Join-Path $unit ($base + '.out.txt')
$err  = Join-Path $unit ($base + '.err.txt')
$h = Get-FileHash -Path $exe -Algorithm SHA256
'ANCHOR_BYTES=' + (Get-Item $exe).Length
'ANCHOR_SHA=' + $h.Hash
$p = Start-Process -FilePath $exe -ArgumentList @('run', (Join-Path $unit $Script)) -NoNewWindow -Wait -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
'EXIT=' + $p.ExitCode
