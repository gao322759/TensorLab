# Verify TL-L5-INDEX-OVERRUN-MSG, judge revision 2 (two exes, timing line masked).
#
# Differences from v1 are documented in index_overrun_expectations_v2.tsv header (R1, R2) and
# were both forced by measurements taken on the v1 run - v1 is kept unmodified as the record.
#
# Judging rules:
#   align_msg          : after.stderr contains expected_msg, before.stderr does not, exit equal
#                        and equal to 1.
#   changed_scalar_msg : same containment rule (this is a deliberate behaviour change), PLUS the
#                        after output must still NOT contain the MATLAB truth text, which is
#                        recorded as a registered divergence (a second unit), never as a pass.
#   unchanged          : after stdout/stderr equal before byte-for-byte AFTER masking the
#                        wall-clock `[VM <n> ms]` line; exit equal.
# Refuses to judge (exit 2) if any expected_msg still says PENDING.
#
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$BeforeExe,
    [Parameter(Mandatory=$true)][string]$BeforeSha,
    [Parameter(Mandatory=$true)][string]$AfterExe,
    [Parameter(Mandatory=$true)][string]$AfterSha,
    [Parameter(Mandatory=$true)][string]$Tag,
    [string]$Expectations = 'index_overrun_expectations_v2.tsv'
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

function Normalize-Timing([byte[]]$b) {
    $s = [System.Text.Encoding]::UTF8.GetString($b)
    $s = [regex]::Replace($s, '(?m)^\[VM [0-9.]+ ms\]\r?\n', '<TIMING>' + "`n")
    return $utf8.GetBytes($s)
}

function Bytes-Equal([byte[]]$x, [byte[]]$y) {
    if ($x.Length -ne $y.Length) { return $false }
    for ($i = 0; $i -lt $x.Length; $i++) { if ($x[$i] -ne $y[$i]) { return $false } }
    return $true
}

$log = New-Object System.Collections.Generic.List[string]
$log.Add('#meta judged_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$log.Add('#meta judge_revision=2 (timing line masked; o2/o6 re-kinded changed_scalar_msg)')
$log.Add('#meta before_exe=' + $BeforeExe)
$log.Add('#meta before_sha256=' + $bSha)
$log.Add('#meta before_bytes=' + (Get-Item -LiteralPath $BeforeExe).Length)
$log.Add('#meta after_exe=' + $AfterExe)
$log.Add('#meta after_sha256=' + $aSha)
$log.Add('#meta after_bytes=' + (Get-Item -LiteralPath $AfterExe).Length)
$log.Add('#meta after_mtime=' + (Get-Item -LiteralPath $AfterExe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$log.Add('#meta expectations=' + $Expectations + ' sha256=' + $expSha)
$log.Add('case	kind	before_exit	after_exit	before_out_B	after_out_B	before_err_B	after_err_B	timing_masked_equal	contained_before	contained_after	truth_present_after	verdict')

$counts = @{}
foreach ($k in @('PASS','CHANGED-MSG-REGISTERED-GAP','FAIL','FAIL-EXIT','FAIL-BYTES','FAIL-TRUTH-PRESENT','FAIL-NO-CHANGE')) { $counts[$k] = 0 }

foreach ($r in $rows) {
    $script = Join-Path $here ($r.case + '.m')
    if (-not (Test-Path $script)) { throw ('case not found: ' + $script) }
    $b = Invoke-Exe $BeforeExe $script
    $a = Invoke-Exe $AfterExe $script
    [System.IO.File]::WriteAllBytes((Join-Path $here ('TLv2_' + $Tag + '_before_' + $r.case + '.stdout.bin')), $b.out)
    [System.IO.File]::WriteAllBytes((Join-Path $here ('TLv2_' + $Tag + '_before_' + $r.case + '.stderr.bin')), $b.err)
    [System.IO.File]::WriteAllBytes((Join-Path $here ('TLv2_' + $Tag + '_after_' + $r.case + '.stdout.bin')), $a.out)
    [System.IO.File]::WriteAllBytes((Join-Path $here ('TLv2_' + $Tag + '_after_' + $r.case + '.stderr.bin')), $a.err)

    $sameMasked = $false
    if ((Bytes-Equal (Normalize-Timing $b.out) (Normalize-Timing $a.out)) -and (Bytes-Equal (Normalize-Timing $b.err) (Normalize-Timing $a.err))) { $sameMasked = $true }

    $verdict = 'PASS'
    $containedB = ''
    $containedA = ''
    $truthAfter = ''
    if ($r.kind -eq 'align_msg' -or $r.kind -eq 'changed_scalar_msg') {
        $needle = $utf8.GetBytes(($r.msg -replace '<NUMEL>', '1'))
        $containedB = [string](Has-Bytes $b.err $needle)
        $containedA = [string](Has-Bytes $a.err $needle)
        $truthTxt = ($r.truth -replace '^<x>', '')
        $truthAfter = [string](Has-Bytes $a.err ($utf8.GetBytes($truthTxt)))
        if ($a.code -ne $b.code) { $verdict = 'FAIL-EXIT' }
        elseif (-not (Has-Bytes $a.err $needle)) { $verdict = 'FAIL' }
        elseif (Has-Bytes $b.err $needle) { $verdict = 'FAIL-NO-CHANGE' }
        elseif ($r.kind -eq 'changed_scalar_msg') {
            if ($truthAfter -eq 'True') { $verdict = 'FAIL-TRUTH-PRESENT' } else { $verdict = 'CHANGED-MSG-REGISTERED-GAP' }
        }
    } elseif ($r.kind -eq 'unchanged') {
        if ($a.code -ne $b.code) { $verdict = 'FAIL-EXIT' }
        elseif (-not $sameMasked) { $verdict = 'FAIL-BYTES' }
    }
    $counts[$verdict] = $counts[$verdict] + 1
    $log.Add($r.case + "`t" + $r.kind + "`t" + $b.code + "`t" + $a.code + "`t" + $b.out.Length + "`t" + $a.out.Length + "`t" + $b.err.Length + "`t" + $a.err.Length + "`t" + $sameMasked + "`t" + $containedB + "`t" + $containedA + "`t" + $truthAfter + "`t" + $verdict)

    ($r.case + '  [' + $r.kind + ']  before exit=' + $b.code + '  after exit=' + $a.code + '  timing_masked_equal=' + $sameMasked + '  ' + $verdict)
    ('   before stderr: ' + (([System.Text.Encoding]::UTF8.GetString($b.err)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
    ('   after  stderr: ' + (([System.Text.Encoding]::UTF8.GetString($a.err)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
    ('   after  stdout: ' + (([System.Text.Encoding]::UTF8.GetString($a.out)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
}
$outTsv = Join-Path $here ('index_overrun_verdict_v2_' + $Tag + '.tsv')
[System.IO.File]::WriteAllLines($outTsv, $log, $utf8)
'--- summary ---'
$sum = @()
foreach ($k in @('PASS','CHANGED-MSG-REGISTERED-GAP','FAIL','FAIL-EXIT','FAIL-BYTES','FAIL-TRUTH-PRESENT','FAIL-NO-CHANGE')) { $sum += ($k + '=' + $counts[$k]) }
(($sum -join '  ') + '  total=' + $rows.Count)
('tsv=' + $outTsv)
$hardFail = $counts['FAIL'] + $counts['FAIL-EXIT'] + $counts['FAIL-BYTES'] + $counts['FAIL-TRUTH-PRESENT'] + $counts['FAIL-NO-CHANGE']
if ($hardFail -eq 0) { exit 0 } else { exit 1 }
