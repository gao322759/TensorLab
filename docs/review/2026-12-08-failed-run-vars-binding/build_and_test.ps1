# Detached build + 2 test suites runner (ASCII only), one window.
# -Root <repo> -Done <done.txt> -OutDir <dir> -CargoExe <cargo.exe>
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

& $CargoExe build -j 1 -p tl-cli -p tl-mcp-server *> (Join-Path $OutDir 'build_fix3.log')
Stamp ('EXIT_BUILD=' + $LASTEXITCODE)

& $CargoExe test -j 1 -p tl-commands --test adversarial *> (Join-Path $OutDir 'test_adversarial.log')
Stamp ('EXIT_TEST_ADVERSARIAL=' + $LASTEXITCODE)

& $CargoExe test -j 1 -p tl-kernel *> (Join-Path $OutDir 'test_tl_kernel.log')
Stamp ('EXIT_TEST_TL_KERNEL=' + $LASTEXITCODE)

Stamp ('FINISHED=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
