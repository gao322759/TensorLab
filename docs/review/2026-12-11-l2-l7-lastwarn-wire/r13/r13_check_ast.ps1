# r13_check_ast.ps1 -- parse-only syntax check of r13_run_all.ps1 (nothing is executed).
$p = Join-Path $PSScriptRoot 'r13_run_all.ps1'
$tokens = $null
$errs = $null
[System.Management.Automation.Language.Parser]::ParseFile($p, [ref]$tokens, [ref]$errs) | Out-Null
if ($null -eq $errs -or $errs.Count -eq 0) { 'AST_OK|' + $p + '|TOKENS=' + $tokens.Count }
else {
    foreach ($e in $errs) { 'AST_ERR|line ' + $e.Extent.StartLineNumber + '|' + $e.Message }
}
