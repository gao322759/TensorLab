param([Parameter(Mandatory=$true)][string]$CaseDir,[Parameter(Mandatory=$true)][string]$RawDir,[Parameter(Mandatory=$true)][string]$MatlabExe,[Parameter(Mandatory=$true)][string]$Stage)
# MATLAB here emits UTF-8 on both streams (measured: reading it as GBK yields mojibake).
# Capture as UTF-8 and store UTF-8 so the diagnostic wording stays verbatim.
if(-not(Test-Path $RawDir)){ New-Item -ItemType Directory -Path $RawDir -Force | Out-Null }
if(-not(Test-Path $Stage)){ New-Item -ItemType Directory -Path $Stage -Force | Out-Null }
$files = Get-ChildItem $CaseDir -Filter *.m | Sort-Object Name
"ML_CASES=$($files.Count)"
$enc = New-Object Text.UTF8Encoding($false)
$exits = @("case`texit")
foreach($f in $files){
  $name = [IO.Path]::GetFileNameWithoutExtension($f.Name)
  $staged = Join-Path $Stage ($name + '.m')
  Copy-Item $f.FullName $staged -Force
  $psi = New-Object Diagnostics.ProcessStartInfo
  $psi.FileName = $MatlabExe
  $psi.Arguments = "-batch `"run('$staged')`""
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError  = $true
  $psi.UseShellExecute = $false
  $psi.StandardOutputEncoding = $enc
  $psi.StandardErrorEncoding  = $enc
  $p = [Diagnostics.Process]::Start($psi)
  $so = $p.StandardOutput.ReadToEnd()
  $se = $p.StandardError.ReadToEnd()
  $p.WaitForExit()
  $o = Join-Path $RawDir ($name + '_ml.out.bin')
  $e = Join-Path $RawDir ($name + '_ml.err.bin')
  [IO.File]::WriteAllText($o, $so, $enc)
  [IO.File]::WriteAllText($e, $se, $enc)
  $exits += ("{0}`t{1}" -f $name, $p.ExitCode)
  "{0} exit={1} outB={2} errB={3}" -f $name, $p.ExitCode, (Get-Item $o).Length, (Get-Item $e).Length
}
[IO.File]::WriteAllText((Join-Path $RawDir 'EXITS-ml.tsv'), (($exits -join "`n") + "`n"), $enc)