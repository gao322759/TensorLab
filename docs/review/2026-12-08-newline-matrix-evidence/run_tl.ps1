# Run all evidence cases with the FROZEN exe copy (zero build; never target\debug).
# NOTE: keep this script ASCII-only: Windows PowerShell 5.1 reads .ps1 as ANSI, so
# non-ASCII literals (e.g. the repo path) get mangled and Test-Path fails.
# NOTE 2: Start-Process -PassThru leaves ExitCode $null under PS 5.1 and keeps the
#         redirect handle open, so we drive System.Diagnostics.Process directly.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File run_tl.ps1
$ErrorActionPreference = 'Stop'
$dir = $PSScriptRoot
$repo = (Resolve-Path (Join-Path $dir '..\..\..')).Path
$exe = Join-Path $repo 'target\artifacts\tensorlab-printfg-614f2b43-20261207-211112.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw ('frozen exe missing: ' + $exe) }
$utf8 = New-Object System.Text.UTF8Encoding($false)

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add("case`texit`tout_bytes`terr_bytes`tstdout_oneline`tstderr_oneline")

foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter '*.m' | Where-Object { $_.Name -notlike 'matlab_*' } | Sort-Object Name)) {
  $base = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $exe
  $psi.Arguments = 'run "' + $f.FullName + '"'
  $psi.WorkingDirectory = $dir
  $psi.UseShellExecute = $false
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.CreateNoWindow = $true
  $pr = New-Object System.Diagnostics.Process
  $pr.StartInfo = $psi
  $null = $pr.Start()
  $so = $pr.StandardOutput.ReadToEnd()
  $se = $pr.StandardError.ReadToEnd()
  $exited = $pr.WaitForExit(60000)
  if (-not $exited) { try { $pr.Kill() } catch {} }
  $code = if ($exited) { [string]$pr.ExitCode } else { 'TIMEOUT' }
  [System.IO.File]::WriteAllText((Join-Path $dir ($base + '.tl.out.txt')), $so, $utf8)
  [System.IO.File]::WriteAllText((Join-Path $dir ($base + '.tl.err.txt')), $se, $utf8)
  $soLen = $utf8.GetByteCount($so)
  $seLen = $utf8.GetByteCount($se)
  $soOne = ($so -replace "`r?`n", ' | ').Trim()
  $seOne = ($se -replace "`r?`n", ' | ').Trim()
  if ($soOne.Length -gt 300) { $soOne = $soOne.Substring(0,300) + '...' }
  if ($seOne.Length -gt 300) { $seOne = $seOne.Substring(0,300) + '...' }
  $rows.Add(($base + "`t" + $code + "`t" + $soLen + "`t" + $seLen + "`t" + $soOne + "`t" + $seOne))
}
[System.IO.File]::WriteAllLines((Join-Path $dir 'tl_results.tsv'), $rows, $utf8)
"done cases=$($rows.Count - 1) exe=$exe"
