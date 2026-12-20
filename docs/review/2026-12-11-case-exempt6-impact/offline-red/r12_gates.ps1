# r12_gates.ps1  (ASCII only)  -- three gates on the SAME tree, no CARGO_TARGET_DIR, no code edits.
# Root derived from $PSScriptRoot so no CJK literal enters this file (R23).
$RootDir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$LogDir = 'F:\tl_tmp\r12'
$CargoExe = 'C:\Users\admin\.cargo\bin\cargo.exe'
if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Path $LogDir | Out-Null }
Set-Location -LiteralPath $RootDir
Write-Host ('ROOT=' + $RootDir)
Write-Host ('CARGO=' + $CargoExe)
Write-Host ('TARGET_DIR_ENV_SET=' + [bool]$env:CARGO_TARGET_DIR)

function RunGate([string]$GateName, [string[]]$GateArgs, [string]$LogName) {
  $LogPath = Join-Path $LogDir $LogName
  ('=== BEGIN {0} {1} ===' -f $GateName, (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) | Out-File -FilePath $LogPath -Encoding utf8
  ('CARGO={0}' -f $CargoExe) | Out-File -FilePath $LogPath -Append -Encoding utf8
  ('ARGS={0}' -f ($GateArgs -join ' ')) | Out-File -FilePath $LogPath -Append -Encoding utf8
  ('CARGO_TARGET_DIR_SET={0}' -f [bool]$env:CARGO_TARGET_DIR) | Out-File -FilePath $LogPath -Append -Encoding utf8
  $Global:LastGateCode = 999
  & $CargoExe @GateArgs 2>&1 | Out-File -FilePath $LogPath -Append -Encoding utf8
  $GateCode = $LASTEXITCODE
  ('EXIT={0}' -f $GateCode) | Out-File -FilePath $LogPath -Append -Encoding utf8
  ('=== END {0} {1} ===' -f $GateName, (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) | Out-File -FilePath $LogPath -Append -Encoding utf8
  Write-Host ('GATE {0} EXIT={1} LOG={2}' -f $GateName, $GateCode, $LogPath)
}

RunGate 'cargo-test' @('test') 'gate-cargo-test.log'
RunGate 'xtask-layers' @('run', '-p', 'xtask', '--', 'layers') 'gate-xtask-layers.log'
RunGate 'cargo-fmt-check' @('fmt', '--all', '--check') 'gate-cargo-fmt.log'
Write-Host ('ALL GATES DONE ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
