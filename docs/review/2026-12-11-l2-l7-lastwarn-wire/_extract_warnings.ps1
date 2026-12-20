# ASCII-only. Extract the report-warnings set from a stderr capture.
# Report warnings are printed by apps/tl-cli/src/main.rs:545-547 as "Warning: <message>".
param([string]$ErrFile, [string]$OutFile)
$unit = $PSScriptRoot
$src = Join-Path $unit $ErrFile
$dst = Join-Path $unit $OutFile
$lines = [System.IO.File]::ReadAllLines($src)
$warn = @()
foreach ($l in $lines) { if ($l.StartsWith('Warning: ')) { $warn += $l.Substring(9) } }
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('KIND|report-warnings-set')
[void]$sb.AppendLine('SOURCE|stderr lines matching ^Warning: ')
[void]$sb.AppendLine('COUNT|' + $warn.Count)
for ($i = 0; $i -lt $warn.Count; $i++) { [void]$sb.AppendLine(('CELL|{0}|{1}' -f ($i + 1), $warn[$i])) }
[System.IO.File]::WriteAllText($dst, $sb.ToString())
$b = [System.IO.File]::ReadAllBytes($dst)
$lf = 0
$cr = 0
foreach ($x in $b) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
'WROTE=' + $dst
'BYTES=' + $b.Length
'LF=' + $lf
'CR=' + $cr
'SHA=' + (Get-FileHash -Path $dst -Algorithm SHA256).Hash
