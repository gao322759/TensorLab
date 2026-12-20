param([Parameter(Mandatory=$true)][string]$CaseDir,[Parameter(Mandatory=$true)][string]$RawDir,[Parameter(Mandatory=$true)][string]$Exe,[string]$Tag='r11',[int]$TimeoutMs=90000)
if(-not(Test-Path $RawDir)){ New-Item -ItemType Directory -Path $RawDir -Force | Out-Null }
$files = Get-ChildItem $CaseDir -Filter *.m | Sort-Object Name
"TL_CASES=$($files.Count) EXE=$Exe"
$enc = New-Object Text.UTF8Encoding($false)
$exits = @("case`texit")
foreach($f in $files){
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
  $o = Join-Path $RawDir ($name + '_' + $Tag + '.out.bin')
  $e = Join-Path $RawDir ($name + '_' + $Tag + '.err.bin')
  [IO.File]::WriteAllText($o, $so, $enc)
  [IO.File]::WriteAllText($e, $se, $enc)
  $exits += ("{0}`t{1}" -f $name, $p.ExitCode)
  "{0} exit={1} outB={2} errB={3}" -f $name, $p.ExitCode, (Get-Item $o).Length, (Get-Item $e).Length
}
[IO.File]::WriteAllText((Join-Path $RawDir ('EXITS-' + $Tag + '.tsv')), (($exits -join "`n") + "`n"), $enc)