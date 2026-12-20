# ASCII only (PS 5.1 reads .ps1 as ANSI). No non-ASCII literal in this file: anchors on $PSScriptRoot.
$ErrorActionPreference = 'Stop'
$p = Join-Path $PSScriptRoot 'apply_patch.ps1'
$lines = [System.IO.File]::ReadAllLines($p)
$tokens = @('match', '=>', 'if', 'else', 'return', '&&', '||', '==', '!=', '<', '>')
$sites = New-Object System.Collections.Generic.List[object]
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^\s*old = ') { $sites.Add(@(($i + 1), $lines[$i])) }
}
"check_script   = check_anchor_tokens.ps1"
"anchor_file    = apply_patch.ps1"
"anchor_rule    = ^\s*old = "
"tokens_checked = " + ($tokens -join ' ')
"old_lines_found = " + $sites.Count
foreach ($s in $sites) {
    $hit = New-Object System.Collections.Generic.List[string]
    foreach ($t in $tokens) {
        if ($s[1].Contains($t)) { $hit.Add($t) }
    }
    if ($hit.Count -eq 0) {
        "line $($s[0]): tokens_hit = NONE"
    } else {
        "line $($s[0]): tokens_hit = " + ($hit -join ',')
    }
}
