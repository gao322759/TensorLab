$ErrorActionPreference = 'Continue'
$env:PATH = "C:\Users\admin\.cargo\bin;D:\Program Files\Git\cmd;" + $env:PATH
$env:GIT_PAGER = 'cat'
$root = 'F:\软件开发\TensorLab'
Set-Location $root
$logDir = 'C:\Users\admin\AppData\Local\Temp\tl-gates'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$summary = Join-Path $logDir 'summary.tsv'
Remove-Item $summary -ErrorAction SilentlyContinue

function Fingerprint {
  $s = (git status --porcelain -uno | Out-String)
  $d = (git diff | Out-String)
  $h = (git rev-parse HEAD).Trim()
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($s + "`n" + $d)
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $hash = (($sha.ComputeHash($bytes)) | ForEach-Object { $_.ToString('x2') }) -join ''
  $n = (($s -split "`n") | Where-Object { $_.Trim() -ne '' }).Count
  return "HEAD=$h dirtyTracked=$n diffSha256=$hash"
}

function Log([string]$line) { Add-Content -Path $summary -Value $line -Encoding utf8 }

function Run-Step {
  param([string]$Name, [string]$Exe, [string[]]$Argv)
  $t0 = Get-Date
  $out = Join-Path $logDir "$Name.log"
  Write-Output "===== STEP $Name : $Exe $($Argv -join ' ') ====="
  $global:LASTEXITCODE = 0
  & $Exe @Argv 2>&1 | Tee-Object -FilePath $out | Out-Null
  $rc = $LASTEXITCODE
  $secs = [int]((Get-Date) - $t0).TotalSeconds
  Log "$Name`tEXIT=$rc`tSECONDS=$secs`tCMD=$Exe $($Argv -join ' ')"
  Write-Output "===== STEP $Name DONE exit=$rc secs=$secs ====="
}

Log "RUN_START`t$(Get-Date -Format o)`t$(Fingerprint)"

Run-Step 'layers'  'cargo' @('run','-p','xtask','--','layers')
Log "AFTER_LAYERS`t$(Fingerprint)"

Run-Step 'test'    'cargo' @('test','--workspace','-j','2')
Log "AFTER_TEST`t$(Fingerprint)"

Run-Step 'build-cli' 'cargo' @('build','-p','tl-cli')
Run-Step 'compare' 'node' @('tests/toolbox_compare.mjs','--matlab','D:/Program Files/MATLAB/R2026a/bin/win64/MATLAB.exe')
Log "AFTER_COMPARE`t$(Fingerprint)"

Log "RUN_END`t$(Get-Date -Format o)"
Write-Output "ALL_STEPS_FINISHED"
