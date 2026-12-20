param(
    [string]$Exe = '',
    [string]$Out = '',
    [string[]]$Scripts = @('inv_after_probe', 'newcells_tl_probe', 'zerocells_tl_probe')
)
$ErrorActionPreference = 'Stop'
$unit = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$root = (Resolve-Path (Join-Path $unit '..\..\..')).Path
$fx   = Join-Path $root '.tmp\stage\inv'
if ($Exe -eq '') { $Exe = Join-Path $unit 'exe-frozen\tensorlab-E223E4F4.exe' }
if ($Out -eq '') { $Out = Join-Path $unit 'raw-inv-after-r10' }
$expect = 'E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396'

$fi0 = Get-Item -LiteralPath $Exe
$sha0 = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
"REPO_ROOT=$root"
"EXE=$Exe"
"EXE_BYTES=$($fi0.Length)"
"EXE_MTIME=$($fi0.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff'))"
"EXE_SHA=$sha0"
"SHA_MATCH_E223=$($sha0 -eq $expect)"
if ($sha0 -ne $expect) { throw ('frozen exe sha mismatch: ' + $sha0) }
if (-not (Test-Path -LiteralPath $Out)) { New-Item -ItemType Directory -Path $Out | Out-Null }
$env:TENSORLAB_RUN_TIMEOUT_MS = '180000'

foreach ($name in $Scripts) {
    $src = Join-Path $fx ($name + '.m')
    if (-not (Test-Path -LiteralPath $src)) { throw ('probe missing: ' + $src) }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = 'run "' + $src + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.WorkingDirectory = $fx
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
