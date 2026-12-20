# ASCII-only. Run a .m probe on a given exe, recording the A/B evidence NEXT TO the run.
# Leader 03:42: B must not be captured once at landing; it must be recorded at every cell run.
#   A = the exe actually contains the lastwarn builtin (string marker present)
#   B = the toolbox .m has exited resolution (no lastwarn.m; lastwarn.m.disabled present)
param(
    [Parameter(Mandatory = $true)][string]$Script,
    [string]$Exe = ''
)
$unit = $PSScriptRoot
$repo = Split-Path (Split-Path (Split-Path $unit -Parent) -Parent) -Parent
if ($Exe -eq '') {
    $Exe = Join-Path (Split-Path $unit -Parent) '2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe'
}
$base = [System.IO.Path]::GetFileNameWithoutExtension($Script)
$out = Join-Path $unit ($base + '.out.txt')
$err = Join-Path $unit ($base + '.err.txt')
$log = Join-Path $unit 'ab-log.txt'

# ---- A: builtin present in this exe? ----
$marker = 'lastwarn: too many input arguments'
$found = $false
try {
    $p = Start-Process -FilePath 'findstr.exe' -ArgumentList @('/C:' + $marker, $Exe) -NoNewWindow -Wait -PassThru -RedirectStandardOutput (Join-Path $unit '_a_probe.tmp.txt') -RedirectStandardError (Join-Path $unit '_a_probe.err.tmp.txt')
    $found = ($p.ExitCode -eq 0)
} catch {
    $found = $false
}
$A = if ($found) { 'PRESENT' } else { 'ABSENT' }

# ---- B: which form of the toolbox function is on disk? ----
$mPath = Join-Path $repo 'toolbox\ml_lang_lastwarn\lastwarn.m'
$dPath = $mPath + '.disabled'
$Bm = Test-Path -LiteralPath $mPath
$Bd = Test-Path -LiteralPath $dPath

$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
$exeBytes = (Get-Item -LiteralPath $Exe).Length
$exeMtime = (Get-Item -LiteralPath $Exe).LastWriteTimeUtc.ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ')
$ts = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ss')

'EXE=' + $Exe
'EXE_BYTES=' + $exeBytes
'EXE_SHA=' + $exeSha
'EXE_MTIME_UTC=' + $exeMtime
'A_BUILTIN_IN_EXE=' + $A
'B_LASTMARN_M_EXISTS=' + $Bm
'B_LASTMARN_DISABLED_EXISTS=' + $Bd

$proc = Start-Process -FilePath $Exe -ArgumentList @('run', (Join-Path $unit $Script)) -NoNewWindow -Wait -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
'EXIT=' + $proc.ExitCode

$line = ('RUN|{0}|{1}|exe_sha={2}|A={3}|B_m={4}|B_disabled={5}|exit={6}' -f $ts, $Script, $exeSha, $A, $Bm, $Bd, $proc.ExitCode)
Add-Content -LiteralPath $log -Value $line
'LOG_LINE=' + $line
Remove-Item -LiteralPath (Join-Path $unit '_a_probe.tmp.txt') -ErrorAction SilentlyContinue
Remove-Item -LiteralPath (Join-Path $unit '_a_probe.err.tmp.txt') -ErrorAction SilentlyContinue
