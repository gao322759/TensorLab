# Regression four-run for FORMAT delivery, tagged B3569631 window.
# ASCII only. Each run: raw stdout+stderr to its own log, exit code recorded from $LASTEXITCODE.
param(
    [string]$Tag = 'B3569631'
)
$ErrorActionPreference = 'Continue'
$here = $PSScriptRoot
$repo = (Resolve-Path (Join-Path $here '..\..\..')).Path
$cargo = 'C:\Users\admin\.cargo\bin\cargo.exe'
$env:TEMP = Join-Path $repo ('.tmp\temp_tests_' + $Tag)
$env:TMP = $env:TEMP
if (-not (Test-Path $env:TEMP)) { New-Item -ItemType Directory -Path $env:TEMP -Force | Out-Null }
$runs = @(
    @{ name = 'runmat_runtime_format'; args = @('test', '-j', '1', '-p', 'runmat-runtime', 'format') },
    @{ name = 'runmat_core';           args = @('test', '-j', '1', '-p', 'runmat-core') },
    @{ name = 'tl_commands_engine_contract'; args = @('test', '-j', '1', '-p', 'tl-commands', '--test', 'engine_contract') },
    @{ name = 'tl_kernel';             args = @('test', '-j', '1', '-p', 'tl-kernel') }
)
$summary = New-Object System.Collections.Generic.List[string]
$summary.Add('#meta tag=' + $Tag)
$summary.Add('#meta started=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
foreach ($r in $runs) {
    $log = Join-Path $here ('test_' + $r.name + '_' + $Tag + '.log')
    $started = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    $t0 = Get-Date
    & $cargo @($r.args) 2>&1 | Out-File -LiteralPath $log -Encoding UTF8
    $code = $LASTEXITCODE
    $el = [int]((Get-Date) - $t0).TotalSeconds
    $summary.Add(($r.name + ' | start=' + $started + ' | exit=' + $code + ' | elapsed_sec=' + $el + ' | log=' + $log))
}
$summary.Add('#meta finished=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$out = Join-Path $here ('verify_tests_' + $Tag + '.txt')
[System.IO.File]::WriteAllLines($out, $summary.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
'DONE'
