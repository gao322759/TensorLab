# Capture the PRE-FIX TL output (per-entry newline padding still active) for the
# t-case scripts that build one line from several fprintf chunks. Must run while
# target\debug\tensorlab.exe is still the pre-build binary; records the exe
# triple so the baseline can never be confused with a later exe.
# ASCII only (PS 5.1 reads .ps1 as ANSI); CJK paths are derived, never stored.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$proj = (Resolve-Path (Join-Path $here '..\..\..')).Path
$caseDir = (Resolve-Path (Join-Path $here '..\2026-12-08-cell-space-sep-precheck')).Path
$exe = Join-Path $proj 'target\debug\tensorlab.exe'
$utf8 = New-Object System.Text.UTF8Encoding($false)
if (-not (Test-Path $exe)) { throw "exe missing: $exe" }

function Invoke-Capture([string]$fileName, [string]$argLine, [string]$workDir) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $fileName
    $psi.Arguments = $argLine
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $utf8
    $psi.StandardErrorEncoding = $utf8
    $psi.WorkingDirectory = $workDir
    $p = [System.Diagnostics.Process]::Start($psi)
    $soTask = $p.StandardOutput.ReadToEndAsync()
    $seTask = $p.StandardError.ReadToEndAsync()
    $p.WaitForExit()
    return [pscustomobject]@{ code = $p.ExitCode; so = $soTask.Result; se = $seTask.Result }
}

$sha = (Get-FileHash -Algorithm SHA256 -Path $exe).Hash
$len = (Get-Item $exe).Length
$mtime = (Get-Item $exe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
$now = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')

$cases = @('t1_nospace','t3_bothspace','t4_mixed_len','t5_vars_frontsp','t6_vars_bothsp','t7_vars_nospace','t8_cell_imag')
$groups = @{ 't1_nospace'='accept-judged'; 't3_bothspace'='accept-judged'; 't4_mixed_len'='accept-judged'; 't5_vars_frontsp'='accept-judged'; 't6_vars_bothsp'='not-in-37'; 't7_vars_nospace'='not-in-37'; 't8_cell_imag'='r7-record-only' }

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + $now)
$rows.Add('#meta exe=' + $exe)
$rows.Add('#meta exe_sha256=' + $sha)
$rows.Add('#meta exe_bytes=' + $len)
$rows.Add('#meta exe_mtime=' + $mtime)
$rows.Add('#meta state=PRE-FIX  per-entry newline padding active in apps\tl-cli\src\main.rs print_report and crates\tl-types\src\payload.rs console_text')
$rows.Add('case	group	exit	stdout_line_count	stdout_lines_joined_by_double_pipe')

foreach ($c in $cases) {
    $file = Join-Path $caseDir ($c + '.m')
    $r = Invoke-Capture $exe ('run "' + $file + '"') $proj
    $lines = @($r.so -split "`r?`n" | Where-Object { $_ -ne '' })
    $rows.Add($c + "`t" + $groups[$c] + "`t" + $r.code + "`t" + $lines.Count + "`t" + ($lines -join ' || '))
}

$out = Join-Path $here 'before_baseline_tl.tsv'
[System.IO.File]::WriteAllLines($out, $rows, $utf8)
'--- before baseline captured ---'
('captured_at=' + $now)
('exe_sha256=' + $sha)
('exe_bytes=' + $len)
('exe_mtime=' + $mtime)
('tsv=' + $out)
