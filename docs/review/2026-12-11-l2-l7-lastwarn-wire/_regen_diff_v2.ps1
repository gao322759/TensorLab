param([switch]$Apply)
# Regenerate patch/diagnostics.diff for the landed lastwarn change set (3 files: 2 modified + 1 new).
# Old copy is preserved verbatim as patch/diagnostics.superseded-0330.diff (evidence is never deleted).
$ErrorActionPreference = 'Stop'
$unit = 'F:\软件开发\TensorLab\docs\review\2026-12-11-l2-l7-lastwarn-wire'
$repo = 'F:\软件开发\TensorLab'
$git  = 'C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe'
$rel  = 'third_party/runmat/runmat-runtime/src/builtins/diagnostics'
$out  = Join-Path $unit 'patch\diagnostics.diff'
$old  = Join-Path $unit 'patch\diagnostics.superseded-0330.diff'

$abort = $false
function Fail($m) { Write-Output ('ABORT|' + $m); $script:abort = $true }

Write-Output ('PHASE|' + $(if ($Apply) { 'APPLY' } else { 'DRYRUN' }))

Write-Output '--- 0. preconditions ---'
$st = & $git -c core.autocrlf=false -c core.safecrlf=false -C $repo status --porcelain -- $rel
Write-Output ('GIT_STATUS_LINES=' + ($st | Measure-Object).Count)
$st | ForEach-Object { Write-Output ('GIT  ' + $_) }
if (($st | Measure-Object).Count -ne 3) { Fail 'expected exactly 3 changes in diagnostics/' }
if (-not (Test-Path $old)) { Write-Output ('OLD_DIFF_EXISTS=False (will be preserved as superseded copy)') }
else { $b = [System.IO.File]::ReadAllBytes($old); Write-Output ("OLD_DIFF_EXISTS=True|BYTES=$($b.Length)|SHA=$((Get-FileHash $old -Algorithm SHA256).Hash)") }

Write-Output '--- 1. build the three sections ---'
$mods = @('mod.rs', 'warning.rs')
$sb = New-Object System.Text.StringBuilder
foreach ($n in $mods) {
    $raw = & $git -c core.autocrlf=false -c core.safecrlf=false -C $repo diff --no-color --unified=3 HEAD -- ($rel + '/' + $n)
    $txt = ($raw | Out-String).Replace("`r", '')
    if ([string]::IsNullOrWhiteSpace($txt)) { Fail ("empty_diff:" + $n); continue }
    $h = ([regex]::Matches($txt, '(?m)^@@')).Count
    Write-Output ("SECTION|{0}|HUNKS={1}|BYTES={2}" -f $n, $h, [System.Text.Encoding]::UTF8.GetByteCount($txt))
    [void]$sb.Append($txt)
    if (-not $txt.EndsWith("`n")) { [void]$sb.Append("`n") }
}
# new file section, hand-built (no fabricated blob hash line)
$nw = Join-Path $repo ($rel + '/lastwarn.rs')
if (-not (Test-Path $nw)) { Fail 'lastwarn.rs missing in tree' }
$lines = [System.IO.File]::ReadAllLines($nw)
$bytes = [System.IO.File]::ReadAllBytes($nw)
$lastByte = $bytes[$bytes.Length - 1]
[void]$sb.Append(("diff --git a/{0}/lastwarn.rs b/{0}/lastwarn.rs`n" -f $rel))
[void]$sb.Append("new file mode 100644`n")
[void]$sb.Append("--- /dev/null`n")
[void]$sb.Append(("+++ b/{0}/lastwarn.rs`n" -f $rel))
[void]$sb.Append(("@@ -0,0 +1,{0} @@`n" -f $lines.Length))
foreach ($l in $lines) { [void]$sb.Append('+' + $l + "`n") }
if ($lastByte -ne 10) { Fail 'lastwarn.rs does not end with LF; hand-built hunk would need a no-newline marker' }
Write-Output ("SECTION|lastwarn.rs|LINES={0}|NEW_FILE_HUNK=1|ENDS_WITH_LF={1}" -f $lines.Length, ($lastByte -eq 10))

$diff = $sb.ToString()
Write-Output ("DIFF|BYTES={0}|SHA={1}|CR={2}" -f [System.Text.Encoding]::UTF8.GetByteCount($diff), 'pending', ([regex]::Matches($diff, "`r")).Count)
if ($abort) { Write-Output 'REGEN_VERDICT=ABORT (nothing written)'; exit 2 }

Write-Output '--- 2. apply --check in a throwaway repo built from HEAD ---'
$tmp = Join-Path $env:TEMP ('regen_' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp | Out-Null
$check = Join-Path $tmp 'chk'
New-Item -ItemType Directory -Path (Join-Path $check ($rel -replace '/', '\')) -Force | Out-Null
foreach ($n in $mods) {
    $blob = (& $git -C $repo show ('HEAD:' + $rel + '/' + $n))
    [System.IO.File]::WriteAllText((Join-Path $check (($rel -replace '/', '\') + '\' + $n)), (($blob | Out-String) -replace "`r", ''), (New-Object System.Text.UTF8Encoding($false)))
}
$difffile = Join-Path $tmp 'diag.diff'
[System.IO.File]::WriteAllText($difffile, $diff, (New-Object System.Text.UTF8Encoding($false)))
& $git -C $check init -q
& $git -C $check -c core.autocrlf=false -c core.safecrlf=false add -A
& $git -C $check -c user.email=a@b -c user.name=a commit -q -m base
$prevEap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$chkOut = (& $git -C $check -c core.autocrlf=false -c core.safecrlf=false apply --check -- $difffile 2>&1 | Out-String)
$ok = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = $prevEap
Write-Output ("GIT_APPLY_CHECK|OK={0}" -f $ok)
if (-not $ok) { Write-Output $chkOut; Fail 'git apply --check failed' }

if ($Apply) {
    Write-Output '--- 3. write (preserve old copy first) ---'
    if ((Test-Path $out) -and -not (Test-Path $old)) {
        Copy-Item -LiteralPath $out -Destination $old
        $b = [System.IO.File]::ReadAllBytes($old)
        Write-Output ("SUPERSEDED_COPY|{0}|BYTES={1}|SHA={2}" -f (Split-Path $old -Leaf), $b.Length, (Get-FileHash $old -Algorithm SHA256).Hash)
    }
    [System.IO.File]::WriteAllText($out, $diff, (New-Object System.Text.UTF8Encoding($false)))
    $b = [System.IO.File]::ReadAllBytes($out)
    $cr = 0; $lf = 0; foreach ($x in $b) { if ($x -eq 13) { $cr++ }; if ($x -eq 10) { $lf++ } }
    Write-Output ("WROTE|diagnostics.diff|BYTES={0}|LF={1}|CR={2}|BOM={3}|SHA={4}" -f $b.Length, $lf, $cr, ($b[0] -eq 0xEF), (Get-FileHash $out -Algorithm SHA256).Hash)
}
if ($abort) { Write-Output 'REGEN_VERDICT=ABORT (nothing written)'; exit 2 }
if (-not $Apply) { Write-Output 'DRYRUN_VERDICT=OK'; exit 0 }
Write-Output 'REGEN_VERDICT=OK'
exit 0
