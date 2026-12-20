param(
    [Parameter(Mandatory=$true)][string]$Fx,
    [Parameter(Mandatory=$true)][string]$Out,
    [string]$Exe = ''
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$repo = (Resolve-Path (Join-Path $root '..\..\..')).Path
if ($Exe -eq '') { $Exe = Join-Path $repo 'docs\review\2026-12-09-final-regate\exe-frozen\tensorlab-BB986306.exe' }
$expect = 'BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE'
$sha0 = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
$bytes0 = (Get-Item -LiteralPath $Exe).Length
"EXE=$Exe"
"EXE_BYTES=$bytes0"
"EXE_SHA=$sha0"
"SHA_MATCH=$($sha0 -eq $expect)"
if ($Exe -like '*tensorlab-BB986306.exe' -and $sha0 -ne $expect) { throw ('exe sha mismatch: ' + $sha0) }
if (-not (Test-Path $Out)) { New-Item -ItemType Directory -Path $Out | Out-Null }
$env:TENSORLAB_RUN_TIMEOUT_MS = '180000'
$scripts = Get-ChildItem -LiteralPath $Fx -Filter '*.m' | Where-Object { $_.Name -notlike '_*' } | Sort-Object Name
foreach ($s in $scripts) {
    $name = [System.IO.Path]::GetFileNameWithoutExtension($s.Name)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = 'run "' + $s.FullName + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.WorkingDirectory = $Fx
    $p = [System.Diagnostics.Process]::Start($psi)
    $oms = New-Object System.IO.MemoryStream
    $ems = New-Object System.IO.MemoryStream
    $ot = $p.StandardOutput.BaseStream.CopyToAsync($oms)
    $et = $p.StandardError.BaseStream.CopyToAsync($ems)
    [System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
    $p.WaitForExit()
    $ob = $oms.ToArray(); $eb = $ems.ToArray()
    $of = Join-Path $Out ($name + '.stdout.bin')
    $ef = Join-Path $Out ($name + '.stderr.bin')
    [System.IO.File]::WriteAllBytes($of, $ob)
    [System.IO.File]::WriteAllBytes($ef, $eb)
    $lf = 0; $cr = 0
    foreach ($x in $ob) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
    "=== SCRIPT=$name pid=$($p.Id) ==="
    "EXIT=$($p.ExitCode)"
    "STDOUT_BYTES=$($ob.Length) LF=$lf CR=$cr"
    "STDOUT_SHA=$((Get-FileHash -LiteralPath $of -Algorithm SHA256).Hash)"
    "STDERR_BYTES=$($eb.Length) SHA=$((Get-FileHash -LiteralPath $ef -Algorithm SHA256).Hash)"
    'STDOUT_TEXT:'
    ([System.Text.Encoding]::UTF8.GetString($ob) -replace "`r", '<CR>' -replace "`n", '<LF>')
    'STDERR_TEXT:'
    ([System.Text.Encoding]::UTF8.GetString($eb) -replace "`r", '<CR>' -replace "`n", '<LF>')
}
$post = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
"SHA_MATCH_AFTER=$($post -eq $expect)"
"TAKEN_AT=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')"
