param(
    [Parameter(Mandatory=$true)][string]$Out,
    [Parameter(Mandatory=$true)][string]$Root
)
# Emits the same manifest format as M-BASELINE-20261210.txt
#   columns: sha256  bytes  LF  CR  mtime  relpath   (two spaces between columns)
# Self-check: run BEFORE any edit and diff against that baseline -> expect CHANGED=0.
# NOTE: keep this file ASCII-only. PowerShell 5.1 reads BOM-less .ps1 as ANSI (GBK here),
# so a literal CJK path inside the script would arrive garbled -> pass -Root from the caller.
$ErrorActionPreference = 'Stop'
$exclude = @('target', 'third_party', '.git', '.tmp', 'node_modules', '.agents')
$latin1 = [System.Text.Encoding]::GetEncoding(28591)

$all = Get-ChildItem -LiteralPath $Root -Recurse -File -Filter *.m
$files = New-Object System.Collections.Generic.List[System.IO.FileInfo]
$skipped = 0
foreach ($f in $all) {
    $rel = $f.FullName.Substring($Root.Length + 1)
    $parts = $rel.Split('\')
    $keep = $true
    for ($i = 0; $i -lt ($parts.Length - 1); $i++) {
        foreach ($ex in $exclude) { if ($parts[$i] -eq $ex) { $keep = $false; break } }
        if (-not $keep) { break }
    }
    if ($keep) { $files.Add($f) } else { $skipped++ }
}

$rows = New-Object System.Collections.Generic.List[string]
foreach ($f in $files) {
    $rel = $f.FullName.Substring($Root.Length + 1)
    $b = [System.IO.File]::ReadAllBytes($f.FullName)
    $s = $latin1.GetString($b)
    $lf = $s.Length - $s.Replace("`n", '').Length
    $cr = $s.Length - $s.Replace("`r", '').Length
    $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    $rows.Add($h + '  ' + $b.Length + '  ' + $lf + '  ' + $cr + '  ' + $f.LastWriteTime.ToString('yyyy-MM-ddTHH:mm:ss.fff') + '  ' + $rel)
}
$rows.Sort([System.StringComparer]::OrdinalIgnoreCase)

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('# M-tree manifest (generated)  taken ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'))
[void]$sb.AppendLine('# scope: every *.m under ' + $Root + ' except dirs: ' + ($exclude -join ','))
[void]$sb.AppendLine('# columns: sha256  bytes  LF  CR  mtime  relpath')
[void]$sb.AppendLine('# files: ' + $files.Count)
foreach ($r in $rows) { [void]$sb.AppendLine($r) }
[System.IO.File]::WriteAllText($Out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
'ALL_M=' + $all.Count
'KEPT=' + $files.Count
'SKIPPED=' + $skipped
'OUT=' + $Out
