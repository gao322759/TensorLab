# m_manifest.ps1 - regenerate the *.m manifest in the SAME format as M-BASELINE-20261210.txt
#
# Columns: sha256  bytes  LF  CR  mtime  relpath
# Scope  : every *.m under the repo root, excluding: target, third_party, .git, .tmp, node_modules, .agents
# The scope and the column order must not change, otherwise the whole-tree comparison in
# scripts\m_tree_diff.ps1 would be comparing two different rulers.
#
# Run:
#   powershell -ExecutionPolicy Bypass -File scripts\m_manifest.ps1 -Out M-AFTER-20261210.txt
#
# ASCII ONLY on purpose (PS 5.1 reads a BOM-less .ps1 as ANSI).

param(
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'

$Root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..\..'))
$Exclude = @('target', 'third_party', '.git', '.tmp', 'node_modules', '.agents')

function Get-RelPath {
    param([string]$FullRoot, [string]$FullPath)
    return $FullPath.Substring($FullRoot.Length).TrimStart('\')
}

$files = New-Object System.Collections.Generic.List[string]
$stack = New-Object System.Collections.Generic.Stack[string]
$stack.Push($Root)
while ($stack.Count -gt 0) {
    $dir = $stack.Pop()
    foreach ($sub in [System.IO.Directory]::GetDirectories($dir)) {
        $leaf = [System.IO.Path]::GetFileName($sub)
        if ($Exclude -contains $leaf) { continue }
        $stack.Push($sub)
    }
    foreach ($f in [System.IO.Directory]::GetFiles($dir, '*.m')) {
        $files.Add($f)
    }
}

$lines = New-Object System.Collections.Generic.List[string]
foreach ($f in ($files | Sort-Object)) {
    $b = [System.IO.File]::ReadAllBytes($f)
    $lf = 0; $cr = 0
    foreach ($x in $b) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
    $sha = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash
    $mt = (Get-Item -LiteralPath $f).LastWriteTime.ToString('yyyy-MM-ddTHH:mm:ss.fff')
    $rel = Get-RelPath $Root $f
    $lines.Add(($sha + '  ' + $b.Length + '  ' + $lf + '  ' + $cr + '  ' + $mt + '  ' + $rel))
}

$outPath = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot ('..\' + $Out)))
$head = @(
    ('# M-tree manifest (read-only snapshot)  taken ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')),
    ('# scope: every *.m under ' + $Root + ' except dirs: target,third_party,.git,.tmp,node_modules,.agents'),
    '# columns: sha256  bytes  LF  CR  mtime  relpath'
)
$all = New-Object System.Collections.Generic.List[string]
foreach ($h in $head) { $all.Add($h) }
foreach ($l in $lines) { $all.Add($l) }
$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($outPath, (($all -join "`n") + "`n"), $utf8)
"ROOT=$Root"
"FILES=$($files.Count)"
"WROTE=$outPath"
"BYTES=$((Get-Item -LiteralPath $outPath).Length)"
