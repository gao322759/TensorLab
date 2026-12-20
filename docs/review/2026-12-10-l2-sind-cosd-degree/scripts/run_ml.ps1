param(
    [Parameter(Mandatory=$true)][string]$WorkDir,
    [Parameter(Mandatory=$true)][string]$Stmt,
    [Parameter(Mandatory=$true)][string]$OutFile
)
$ErrorActionPreference = 'Stop'
$ml = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
if (-not (Test-Path -LiteralPath $ml)) { throw ('MATLAB not found: ' + $ml) }
"MATLAB_EXE=$ml"
"MATLAB_BYTES=$((Get-Item -LiteralPath $ml).Length)"
"MATLAB_SHA=$((Get-FileHash -LiteralPath $ml -Algorithm SHA256).Hash)"
"WORKDIR=$WorkDir"
"STMT=$Stmt"
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $ml
$psi.Arguments = '-batch "' + $Stmt + '"'
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.WorkingDirectory = $WorkDir
$p = [System.Diagnostics.Process]::Start($psi)
$oms = New-Object System.IO.MemoryStream
$ems = New-Object System.IO.MemoryStream
$ot = $p.StandardOutput.BaseStream.CopyToAsync($oms)
$et = $p.StandardError.BaseStream.CopyToAsync($ems)
[System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
$p.WaitForExit()
$ob = $oms.ToArray(); $eb = $ems.ToArray()
[System.IO.File]::WriteAllBytes($OutFile, $ob)
[System.IO.File]::WriteAllBytes(($OutFile -replace '\.stdout\.bin$', '.stderr.bin'), $eb)
$lf = 0; $cr = 0
foreach ($x in $ob) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
"EXIT=$($p.ExitCode)"
"STDOUT_BYTES=$($ob.Length) LF=$lf CR=$cr"
"STDOUT_SHA=$((Get-FileHash -LiteralPath $OutFile -Algorithm SHA256).Hash)"
"STDERR_BYTES=$($eb.Length)"
'STDOUT_TEXT:'
([System.Text.Encoding]::UTF8.GetString($ob) -replace "`r", '<CR>' -replace "`n", '<LF>')
'STDERR_TEXT:'
([System.Text.Encoding]::UTF8.GetString($eb) -replace "`r", '<CR>' -replace "`n", '<LF>')
"TAKEN_AT=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')"
