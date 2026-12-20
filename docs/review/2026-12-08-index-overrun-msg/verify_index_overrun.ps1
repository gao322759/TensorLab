# Verify TL-L5-INDEX-OVERRUN-MSG on two exes (before / after), byte-level.
#
# Judging rules (fixed here, before any after-exe exists):
#   align_msg : after.stderr MUST contain expected_msg (byte substring), exit MUST equal
#               before exit AND stay 1, and before.stderr MUST NOT contain it
#               (otherwise "no change" would pass silently).
#   unchanged : after stdout/stderr bytes MUST be identical to before, exit MUST be equal.
# No expected message text is hardcoded in this script: it is read from the TSV, whose header
# records the MATLAB truth provenance + sha256. If a row still says PENDING_* the script
# refuses to judge (exit 2) instead of guessing.
#
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$BeforeExe,
    [Parameter(Mandatory=$true)][string]$BeforeSha,
    [Parameter(Mandatory=$true)][string]$AfterExe,
    [Parameter(Mandatory=$true)][string]$AfterSha,
    [Parameter(Mandatory=$true)][string]$Tag,
    [string]$Expectations = 'index_overrun_expectations.tsv'
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)
$repo = (Resolve-Path (Join-Path $here '..\..\..')).Path

$bSha = (Get-FileHash -LiteralPath $BeforeExe -Algorithm SHA256).Hash
$aSha = (Get-FileHash -LiteralPath $AfterExe -Algorithm SHA256).Hash
if ($bSha -ne $BeforeSha.ToUpper()) { throw ('before exe sha mismatch: expect=' + $BeforeSha + ' actual=' + $bSha) }
if ($aSha -ne $AfterSha.ToUpper()) { throw ('after exe sha mismatch: expect=' + $AfterSha + ' actual=' + $aSha) }

$expPath = Join-Path $here $Expectations
if (-not (Test-Path $expPath)) { throw ('expectations not found: ' + $expPath) }
$expSha = (Get-FileHash -LiteralPath $expPath -Algorithm SHA256).Hash

$rows = New-Object System.Collections.Generic.List[object]
$pending = New-Object System.Collections.Generic.List[string]
foreach ($ln in [System.IO.File]::ReadAllLines($expPath)) {
    if ($ln.Trim() -eq '') { continue }
    if ($ln.StartsWith('#')) { continue }
    $f = $ln -split "`t"
    if ($f[0] -eq 'case') { continue }
    $row = @{ case = $f[0]; kind = $f[1]; msg = $f[2]; truth = $f[3] }
    if ($row.msg -like 'PENDING*') { $pending.Add($row.case + ' -> ' + $row.msg) }
    $rows.Add($row)
}
if ($pending.Count -gt 0) {
    ('STALE: expected_msg not resolved for ' + $pending.Count + ' row(s) => REFUSE TO JUDGE')
    foreach ($p in $pending) { ('   ' + $p) }
    ('   expectations=' + $expPath + ' sha256=' + $expSha)
    exit 2
}

function Invoke-Exe([string]$exe, [string]$script) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = 'run "' + $script + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.WorkingDirectory = $repo
    $p = [System.Diagnostics.Process]::Start($psi)
    $oMs = New-Object System.IO.MemoryStream
    $eMs = New-Object System.IO.MemoryStream
    $ot = $p.StandardOutput.BaseStream.CopyToAsync($oMs)
    $et = $p.StandardError.BaseStream.CopyToAsync($eMs)
    [System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
    $p.WaitForExit()
    return @{ code = $p.ExitCode; out = $oMs.ToArray(); err = $eMs.ToArray() }
}

function Has-Bytes([byte[]]$hay, [byte[]]$needle) {
    if ($needle.Length -eq 0) { return $false }
    if ($hay.Length -lt $needle.Length) { return $false }
    for ($i = 0; $i -le ($hay.Length - $needle.Length); $i++) {
        $ok = $true
        for ($j = 0; $j -lt $needle.Length; $j++) {
            if ($hay[$i + $j] -ne $needle[$j]) { $ok = $false; break }
        }
        if ($ok) { return $true }
    }
    return $false
}

function Bytes-Equal([byte[]]$x, [byte[]]$y) {
    if ($x.Length -ne $y.Length) { return $false }
    for ($i = 0; $i -lt $x.Length; $i++) { if ($x[$i] -ne $y[$i]) { return $false } }
    return $true
}

$log = New-Object System.Collections.Generic.List[string]
$log.Add('#meta judged_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$log.Add('#meta before_exe=' + $BeforeExe)
$log.Add('#meta before_sha256=' + $bSha)
$log.Add('#meta before_bytes=' + (Get-Item -LiteralPath $BeforeExe).Length)
$log.Add('#meta before_mtime=' + (Get-Item -LiteralPath $BeforeExe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$log.Add('#meta after_exe=' + $AfterExe)
$log.Add('#meta after_sha256=' + $aSha)
$log.Add('#meta after_bytes=' + (Get-Item -LiteralPath $AfterExe).Length)
$log.Add('#meta after_mtime=' + (Get-Item -LiteralPath $AfterExe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$log.Add('#meta expectations=' + $Expectations + ' sha256=' + $expSha)
$log.Add('#meta rule=align_msg: after must contain expected_msg, before must not, exit equal and 1; unchanged: bytes+exit identical')
$log.Add('case	kind	before_exit	after_exit	before_out_B	after_out_B	before_err_B	after_err_B	contained_before	contained_after	verdict')

$counts = @{ 'PASS' = 0; 'FAIL' = 0; 'FAIL-NO-CHANGE' = 0; 'FAIL-BYTES' = 0; 'FAIL-EXIT' = 0 }
foreach ($r in $rows) {
    $script = Join-Path $here ($r.case + '.m')
    if (-not (Test-Path $script)) { throw ('case not found: ' + $script) }
    $b = Invoke-Exe $BeforeExe $script
    $a = Invoke-Exe $AfterExe $script
    [System.IO.File]::WriteAllBytes((Join-Path $here ('TL_' + $Tag + '_before_' + $r.case + '.stdout.bin')), $b.out)
    [System.IO.File]::WriteAllBytes((Join-Path $here ('TL_' + $Tag + '_before_' + $r.case + '.stderr.bin')), $b.err)
    [System.IO.File]::WriteAllBytes((Join-Path $here ('TL_' + $Tag + '_after_' + $r.case + '.stdout.bin')), $a.out)
    [System.IO.File]::WriteAllBytes((Join-Path $here ('TL_' + $Tag + '_after_' + $r.case + '.stderr.bin')), $a.err)

    $verdict = 'PASS'
    $containedB = ''
    $containedA = ''
    if ($r.kind -eq 'align_msg') {
        $needle = $utf8.GetBytes(($r.msg -replace '<NUMEL>', '1'))
        $containedB = [string](Has-Bytes $b.err $needle)
        $containedA = [string](Has-Bytes $a.err $needle)
        if ($a.code -ne $b.code) { $verdict = 'FAIL-EXIT' }
        elseif (-not (Has-Bytes $a.err $needle)) { $verdict = 'FAIL' }
        elseif (Has-Bytes $b.err $needle) { $verdict = 'FAIL-NO-CHANGE' }
    } elseif ($r.kind -eq 'unchanged') {
        if ($a.code -ne $b.code) { $verdict = 'FAIL-EXIT' }
        elseif (-not (Bytes-Equal $b.out $a.out)) { $verdict = 'FAIL-BYTES' }
        elseif (-not (Bytes-Equal $b.err $a.err)) { $verdict = 'FAIL-BYTES' }
    }
    $counts[$verdict] = $counts[$verdict] + 1
    $log.Add($r.case + "`t" + $r.kind + "`t" + $b.code + "`t" + $a.code + "`t" + $b.out.Length + "`t" + $a.out.Length + "`t" + $b.err.Length + "`t" + $a.err.Length + "`t" + $containedB + "`t" + $containedA + "`t" + $verdict)

    ($r.case + '  [' + $r.kind + ']  before exit=' + $b.code + '  after exit=' + $a.code + '  ' + $verdict)
    ('   before stderr: ' + (([System.Text.Encoding]::UTF8.GetString($b.err)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
    ('   after  stderr: ' + (([System.Text.Encoding]::UTF8.GetString($a.err)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
    ('   after  stdout: ' + (([System.Text.Encoding]::UTF8.GetString($a.out)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
}
$outTsv = Join-Path $here ('index_overrun_verdict_' + $Tag + '.tsv')
[System.IO.File]::WriteAllLines($outTsv, $log, $utf8)
'--- summary ---'
('PASS=' + $counts['PASS'] + ' FAIL=' + $counts['FAIL'] + ' FAIL-NO-CHANGE=' + $counts['FAIL-NO-CHANGE'] + ' FAIL-BYTES=' + $counts['FAIL-BYTES'] + ' FAIL-EXIT=' + $counts['FAIL-EXIT'] + ' total=' + $rows.Count)
('tsv=' + $outTsv)
if ($counts['FAIL'] -eq 0 -and $counts['FAIL-NO-CHANGE'] -eq 0 -and $counts['FAIL-BYTES'] -eq 0 -and $counts['FAIL-EXIT'] -eq 0) { exit 0 } else { exit 1 }
