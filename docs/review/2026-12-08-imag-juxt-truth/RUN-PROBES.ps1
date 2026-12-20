param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$Tag,
    [int]$TimeoutMs = 90000
)
# Paths derive from $PSScriptRoot on purpose: keeps this file ASCII-only so
# Windows PowerShell 5.1 can never mis-decode it (a CJK literal inside an
# UTF-8-no-BOM .ps1 is read as ANSI -> broken path -> silent empty output).
$Root   = $PSScriptRoot
$CaseDir = Join-Path $Root 'cases'
$RawDir  = Join-Path $Root 'raw'
if (-not (Test-Path $RawDir)) { New-Item -ItemType Directory -Path $RawDir -Force | Out-Null }

if (-not (Test-Path $Exe)) { throw "exe not found: $Exe" }

$files = Get-ChildItem $CaseDir -Filter *.m | Sort-Object Name
"CASES_FOUND=$($files.Count)"
$rows = @()
foreach ($f in $files) {
    $name = [IO.Path]::GetFileNameWithoutExtension($f.Name)
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = "run `"$($f.FullName)`" -TimeoutMs $TimeoutMs"
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError  = $true
    $psi.UseShellExecute = $false
    $psi.StandardOutputEncoding = New-Object Text.UTF8Encoding($false)
    $psi.StandardErrorEncoding  = New-Object Text.UTF8Encoding($false)
    $p = [Diagnostics.Process]::Start($psi)
    $so = $p.StandardOutput.ReadToEnd()
    $se = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    $o = Join-Path $RawDir "$($name)_$Tag.out.bin"
    $e = Join-Path $RawDir "$($name)_$Tag.err.bin"
    [IO.File]::WriteAllText($o, $so, (New-Object Text.UTF8Encoding($false)))
    [IO.File]::WriteAllText($e, $se, (New-Object Text.UTF8Encoding($false)))
    $rows += [pscustomobject]@{
        case = $name
        exit = $p.ExitCode
        outB = (Get-Item $o).Length
        errB = (Get-Item $e).Length
    }
}
$rows | Format-Table -AutoSize | Out-String -Width 200
