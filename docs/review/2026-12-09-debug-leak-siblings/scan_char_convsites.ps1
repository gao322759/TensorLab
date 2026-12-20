# Read-only inventory of the shared numeric-conversion entry points.
#   value_into_tensor_impl  (private, tensor.rs)
#     <- value_into_tensor        (public wrapper, default name "sum")
#     <- value_into_tensor_for    (public wrapper, custom name)
# For every *call site* we record the enclosing fn name (nearest preceding `fn`).
# ASCII only (PS 5.1 reads .ps1 as ANSI); paths derived from $PSScriptRoot.
param(
    [string]$Out = '',
    [string]$OutMd = ''
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$repo = (Resolve-Path (Join-Path $here '..\..\..')).Path
$root = Join-Path $repo 'third_party\runmat'
if (-not (Test-Path $root)) { throw ('missing root ' + $root) }

$callRe = [regex]'(\bvalue_into_tensor_for\s*\(|\bvalue_into_tensor\s*\()'
$fnRe = [regex]'^\s*(?:pub(?:\([^)]*\))?\s+)?(?:async\s+)?(?:unsafe\s+)?fn\s+([A-Za-z0-9_]+)'

$files = Get-ChildItem -LiteralPath $root -Recurse -Filter '*.rs' -File | Sort-Object FullName
$rows = New-Object System.Collections.Generic.List[string]
$fileSet = New-Object System.Collections.Generic.HashSet[string]
$fnSet = New-Object System.Collections.Generic.HashSet[string]
$callTotal = 0
$defLines = New-Object System.Collections.Generic.List[string]

foreach ($f in $files) {
    $lines = [System.IO.File]::ReadAllLines($f.FullName)
    $rel = $f.FullName.Substring($root.Length + 1)
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $line = $lines[$i]
        if ($line -match '^\s*//') { continue }
        if (-not $callRe.IsMatch($line)) { continue }
        # skip the definitions themselves
        if ($line -match '\bfn\s+value_into_tensor') {
            $defLines.Add($rel + "`t" + ($i + 1) + "`t" + $line.Trim())
            continue
        }
        $encl = '<top-level>'
        for ($j = $i; $j -ge 0; $j--) {
            $m = $fnRe.Match($lines[$j])
            if ($m.Success) { $encl = $m.Groups[1].Value; break }
        }
        $kind = 'for'
        if ($line -match '\bvalue_into_tensor\s*\(') { $kind = 'default' }
        [void]$fileSet.Add($rel)
        [void]$fnSet.Add($rel + '::' + $encl)
        $callTotal++
        $rows.Add($rel + "`t" + ($i + 1) + "`t" + $kind + "`t" + $encl)
    }
}

$hdr = @(
    '# value_into_tensor call-site inventory (read-only static scan, no build)',
    '# root=' + $root,
    '# scanned_rs_files=' + $files.Count,
    '# call_sites=' + $callTotal,
    '# distinct_files_with_calls=' + $fileSet.Count,
    '# distinct_file::fn=' + $fnSet.Count,
    '# definition_lines=' + $defLines.Count,
    'file' + "`t" + 'line' + "`t" + 'wrapper' + "`t" + 'enclosing_fn'
)
$all = New-Object System.Collections.Generic.List[string]
foreach ($h in $hdr) { $all.Add($h) }
$all.Add('# --- definitions (not call sites) ---')
foreach ($d in $defLines) { $all.Add('#DEF' + "`t" + $d) }
$all.Add('# --- call sites ---')
foreach ($r in $rows) { $all.Add($r) }

$text = $all -join "`n"
Write-Output ('call_sites=' + $callTotal + '  files=' + $fileSet.Count + '  file::fn=' + $fnSet.Count)
if ($Out -ne '') {
    [System.IO.File]::WriteAllText($Out, $text + "`n", (New-Object System.Text.UTF8Encoding($false)))
    Write-Output ('WROTE_TSV=' + $Out)
}
if ($OutMd -ne '') {
    $md = New-Object System.Collections.Generic.List[string]
    $md.Add('# value_into_tensor 调用面盘点（只读静态扫描）')
    $md.Add('')
    $md.Add('- scanned_rs_files = ' + $files.Count)
    $md.Add('- call_sites = ' + $callTotal)
    $md.Add('- distinct_files_with_calls = ' + $fileSet.Count)
    $md.Add('- distinct_file::fn = ' + $fnSet.Count)
    foreach ($d in $defLines) { $md.Add('- definition: ' + $d) }
    [System.IO.File]::WriteAllLines($OutMd, $md, (New-Object System.Text.UTF8Encoding($false)))
    Write-Output ('WROTE_MD=' + $OutMd)
}
