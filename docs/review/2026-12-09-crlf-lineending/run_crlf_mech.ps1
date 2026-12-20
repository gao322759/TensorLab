# CRLF mechanism probe runner: one MATLAB R2026a -batch, pipe-captured stdout/stderr, byte-level dump.
# ASCII only (PS 5.1 reads .ps1 as ANSI). READ-ONLY apart from its own output files.
# Methods compared, all for the SAME payload set defined in crlf_mech.m:
#   (1) stdout captured through a PIPE  (RedirectStandardOutput = true)
#   (2) file written by MATLAB fopen(...,'w')   (text mode)
#   (3) file written by MATLAB fopen(...,'wb')  (binary mode)
# (2) vs (3) isolates MATLAB's own text-mode behaviour; (1) vs (2) isolates the stream layer.
param(
    [string]$Dir = $PSScriptRoot,
    [int]$CapSeconds = 180
)
$ErrorActionPreference = 'Stop'
$matlab = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
if (-not (Test-Path $matlab)) { throw ('matlab not found: ' + $matlab) }
$script = Join-Path $Dir 'crlf_mech.m'
if (-not (Test-Path $script)) { throw ('script not found: ' + $script) }
$utf8 = New-Object System.Text.UTF8Encoding($false)
foreach ($f in @('fopen_w.txt','fopen_wb.txt')) { $pth = Join-Path $Dir $f; if (Test-Path $pth) { Remove-Item -LiteralPath $pth -Force } }

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $matlab
$psi.Arguments = '-batch "run(''' + $script + ''')"'
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.WorkingDirectory = $Dir
$t0 = Get-Date
$p = [System.Diagnostics.Process]::Start($psi)
$oMs = New-Object System.IO.MemoryStream
$eMs = New-Object System.IO.MemoryStream
$ot = $p.StandardOutput.BaseStream.CopyToAsync($oMs)
$et = $p.StandardError.BaseStream.CopyToAsync($eMs)
$done = $p.WaitForExit($CapSeconds * 1000)
if (-not $done) {
    try { $p.Kill() } catch { }
    ('STATUS=KILLED_CAP seconds=' + $CapSeconds)
    exit 3
}
[System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
$elapsed = [int]((Get-Date) - $t0).TotalSeconds
$ob = $oMs.ToArray()
$eb = $eMs.ToArray()
$outFile = Join-Path $Dir 'crlf_stdout.bin'
$errFile = Join-Path $Dir 'crlf_stderr.bin'
[System.IO.File]::WriteAllBytes($outFile, $ob)
[System.IO.File]::WriteAllBytes($errFile, $eb)

function HexOf([byte[]]$b) { return (($b | ForEach-Object { '{0:X2}' -f $_ }) -join ' ') }
function Annot([byte[]]$b) {
    $sb = New-Object System.Text.StringBuilder
    foreach ($x in $b) {
        if ($x -eq 13) { [void]$sb.Append('<CR>') }
        elseif ($x -eq 10) { [void]$sb.Append('<LF>') }
        else { [void]$sb.Append([char]$x) }
    }
    return $sb.ToString()
}

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta matlab=' + $matlab)
$rows.Add('#meta elapsed_sec=' + $elapsed)
$rows.Add('#meta exit=' + $p.ExitCode)
$rows.Add('#meta capture=pipe(RedirectStandardOutput)')
$rows.Add('channel' + "`t" + 'bytes' + "`t" + 'sha256' + "`t" + 'hex')
$rows.Add('MATLAB_stdout_pipe' + "`t" + $ob.Length + "`t" + (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash + "`t" + (HexOf $ob))
$rows.Add('MATLAB_stderr_pipe' + "`t" + $eb.Length + "`t" + (Get-FileHash -LiteralPath $errFile -Algorithm SHA256).Hash + "`t" + (HexOf $eb))

('EXIT=' + $p.ExitCode + '  ELAPSED_SEC=' + $elapsed + '  TIMED_OUT=' + (-not $done))
('stdout_bytes=' + $ob.Length)
('stdout_hex  = ' + (HexOf $ob))
('stdout_annot= ' + (Annot $ob))
('stderr_bytes=' + $eb.Length)
('stderr_annot= ' + (Annot $eb))

foreach ($f in @('fopen_w.txt','fopen_wb.txt')) {
    $pth = Join-Path $Dir $f
    if (Test-Path $pth) {
        $b = [System.IO.File]::ReadAllBytes($pth)
        $rows.Add(('MATLAB_' + $f) + "`t" + $b.Length + "`t" + (Get-FileHash -LiteralPath $pth -Algorithm SHA256).Hash + "`t" + (HexOf $b))
        ($f + '  bytes=' + $b.Length + '  hex= ' + (HexOf $b))
    } else {
        $rows.Add(('MATLAB_' + $f) + "`tMISSING`t`t")
        ($f + '  MISSING')
    }
}
$tsv = Join-Path $Dir 'crlf_mech_result.tsv'
[System.IO.File]::WriteAllLines($tsv, $rows, $utf8)
('WROTE=' + $tsv + '  bytes=' + (Get-Item -LiteralPath $tsv).Length)
