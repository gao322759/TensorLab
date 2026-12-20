# Capture the CURRENT TL behaviour for the i1..i12 imaginary-juxtaposition grids
# (before any parse_add_sub change) so the truth table has a "before" column.
# ASCII only (PS 5.1 reads .ps1 as ANSI); CJK paths are derived, never stored.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$proj = (Resolve-Path (Join-Path $here '..\..\..')).Path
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

$shaBefore = (Get-FileHash -Algorithm SHA256 -Path $exe).Hash
$cases = @('i1_mat_one_minus2i','i2_mat_one_minus_space_2i','i3_mat_one_minus2','i4_mat_one_minus_space_2',
           'i5_mat_one_minus2i_3','i6_imag_only','i7_vars_nospace','i8_cell_one_minus2i',
           'i9_mat_one_minus2_star_i','i10_mat_bracket_2i_and_2_space_i','i11_vars_a_minus2_1_a_i','i12_mat_one_minus2_i_space')

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta exe=' + $exe)
$rows.Add('#meta exe_sha256=' + $shaBefore)
$rows.Add('#meta exe_bytes=' + (Get-Item $exe).Length)
$rows.Add('#meta exe_mtime=' + (Get-Item $exe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta state=PRE-FIX of parse_add_sub imaginary-literal juxtaposition')
$rows.Add('case	exit	stdout_lines	stderr_first_line	joined')

foreach ($c in $cases) {
    $file = Join-Path $here ($c + '.m')
    $r = Invoke-Capture $exe ('run "' + $file + '"') $proj
    $lines = @($r.so -split "`r?`n" | Where-Object { $_ -ne '' })
    $seFirst = ''
    if ($r.se -ne '') { $seFirst = (($r.se -split "`r?`n")[0]).Trim() }
    $rows.Add($c + "`t" + $r.code + "`t" + $lines.Count + "`t" + $seFirst + "`t" + ($lines -join ' || '))
}

$shaAfter = (Get-FileHash -Algorithm SHA256 -Path $exe).Hash
$rows.Add('#meta exe_sha256_after_capture=' + $shaAfter)
$out = Join-Path $here 'tl_before_imag_juxt.tsv'
[System.IO.File]::WriteAllLines($out, $rows, $utf8)
'--- tl before imag-juxt captured ---'
('exe_sha256_before=' + $shaBefore)
('exe_sha256_after=' + $shaAfter)
('exe_unchanged=' + ($shaBefore -eq $shaAfter))
('tsv=' + $out)
