# r13_selftest.ps1 -- prove the root assertion actually fires (negative branch) and that the
# driver still parses. Nothing here runs the TL probes: the negative-branch copy aborts BEFORE
# any probe invocation, and the -Exe passed is a plain file (Cargo.toml), not an anchor.
#
# A root assertion that is never tested is just a comment, so this file exists to make the
# "silently ran on the wrong root" failure impossible to introduce unnoticed.
$proj = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$review = Split-Path $PSScriptRoot -Parent
$src = Join-Path $PSScriptRoot 'r13_run_all.ps1'
$dst = Join-Path $review 'r13_root_probe_test.ps1'
$fakeExe = Join-Path $proj 'Cargo.toml'

$tokens = $null
$errs = $null
[System.Management.Automation.Language.Parser]::ParseFile($src, [ref]$tokens, [ref]$errs) | Out-Null
if ($null -eq $errs) { $ec = 0 } else { $ec = $errs.Count }
'AST|ERRORS=' + $ec + '|TOKENS=' + $tokens.Count + '|FILE=' + $src
if ($ec -gt 0) { foreach ($e in $errs) { 'AST_ERR|line ' + $e.Extent.StartLineNumber + '|' + $e.Message } }

Copy-Item -LiteralPath $src -Destination $dst -Force
$outf = Join-Path $PSScriptRoot '_selftest_failbranch.out.txt'
$errf = Join-Path $PSScriptRoot '_selftest_failbranch.err.txt'
$p = Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $dst, '-Exe', $fakeExe) -Wait -PassThru -NoNewWindow -RedirectStandardOutput $outf -RedirectStandardError $errf
Remove-Item -LiteralPath $dst -Force
'FAILBRANCH|EXIT=' + $p.ExitCode + '|COPY_ROOT=' + (Split-Path (Split-Path (Split-Path (Split-Path $review -Parent) -Parent) -Parent) -Parent)
'OKROOT|Cargo.toml=' + (Test-Path -LiteralPath (Join-Path $proj 'Cargo.toml')) + '|third_party=' + (Test-Path -LiteralPath (Join-Path $proj 'third_party')) + '|PROJ=' + $proj
if (Test-Path $outf) {
    foreach ($ln in (Get-Content -LiteralPath $outf)) { '  FB|' + $ln }
}
