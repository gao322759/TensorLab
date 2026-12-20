# Detached build runner (ASCII only). Writes EXIT=<code> into $Done when cargo finishes.
# Usage: -Root <repo> -Done <done.txt> -Log <build.log> -CargoExe <cargo.exe>
param(
    [Parameter(Mandatory=$true)][string]$Root,
    [Parameter(Mandatory=$true)][string]$Done,
    [Parameter(Mandatory=$true)][string]$Log,
    [Parameter(Mandatory=$true)][string]$CargoExe
)
$ErrorActionPreference = 'Continue'
Set-Location -LiteralPath $Root
$argv = @('build', '-j', '1', '-p', 'tl-cli', '-p', 'tl-mcp-server')
$stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
[System.IO.File]::WriteAllText($Done, ('STARTED ' + $stamp + "`nCMD=" + $CargoExe + ' ' + ($argv -join ' ') + "`n"))
& $CargoExe @argv *> $Log
$code = $LASTEXITCODE
$txt = 'EXIT=' + $code + "`n" + 'FINISHED=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + "`n"
[System.IO.File]::AppendAllText($Done, $txt)
Write-Output $txt.Trim()
