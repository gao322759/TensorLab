# Detached build + adversarial test (ASCII only), one window.
param(
    [Parameter(Mandatory=$true)][string]$Root,
    [Parameter(Mandatory=$true)][string]$Done,
    [Parameter(Mandatory=$true)][string]$OutDir,
    [Parameter(Mandatory=$true)][string]$CargoExe
)
$ErrorActionPreference = 'Continue'
Set-Location -LiteralPath $Root
function Stamp([string]$s) { [System.IO.File]::AppendAllText($Done, ($s + "`n")) }

[System.IO.File]::WriteAllText($Done, ('STARTED ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + "`n"))

& $CargoExe build -j 1 -p tl-cli -p tl-mcp-server *> (Join-Path $OutDir 'build_fix4.log')
Stamp ('EXIT_BUILD=' + $LASTEXITCODE)

& $CargoExe test -j 1 -p tl-commands --test adversarial *> (Join-Path $OutDir 'test_adversarial_fix4.log')
Stamp ('EXIT_TEST_ADVERSARIAL=' + $LASTEXITCODE)

Stamp ('FINISHED=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
