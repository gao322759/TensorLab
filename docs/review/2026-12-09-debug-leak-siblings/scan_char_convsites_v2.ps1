# v2 (read-only) inventory of the numeric-conversion entry points and their LOCAL COPIES.
#   shared : runmat-runtime/src/builtins/common/tensor.rs
#              value_into_tensor_impl  <- value_into_tensor(value)      (default name "sum")
#                                      <- value_into_tensor_for(name, value)
#                                      <- value_to_tensor(&value)
#   NOTE: a file may *redefine* a fn with the same name; unqualified calls then hit the
#   LOCAL copy, not the shared one. v1 counted names only and therefore over-counted
#   "callers of the shared entry". v2 classifies every call site.
# ASCII only (PS 5.1 reads .ps1 as ANSI); paths derived from $PSScriptRoot.
param(
    [string]$Out = '',
    [string]$OutMd = ''
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$repo = (Resolve-Path (Join-Path $here '..\..\..')).Path
$root = Join-Path $repo 'third_party\runmat'

$names = 'value_into_tensor_for|value_into_tensor|value_to_tensor'
$callRe = [regex]('(' + $names + ')\s*\(')
$defRe = [regex]('^\s*(?:pub(?:\([^)]*\))?\s+)?(?:async\s+)?(?:unsafe\s+)?fn\s+(' + $names + ')\s*\(')
$fnRe = [regex]'^\s*(?:pub(?:\([^)]*\))?\s+)?(?:async\s+)?(?:unsafe\s+)?fn\s+([A-Za-z0-9_]+)'

$files = Get-ChildItem -LiteralPath $root -Recurse -Filter '*.rs' -File | Sort-Object FullName
$rows = New-Object System.Collections.Generic.List[string]
$defs = New-Object System.Collections.Generic.List[string]
$sharedFiles = New-Object System.Collections.Generic.HashSet[string]
$localFiles = New-Object System.Collections.Generic.HashSet[string]
$unknownFiles = New-Object System.Collections.Generic.HashSet[string]
$sharedSites = 0
$localSites = 0
$unknownSites = 0
$sharedFn = New-Object System.Collections.Generic.HashSet[string]

foreach ($f in $files) {
    $lines = [System.IO.File]::ReadAllLines($f.FullName)
    $rel = $f.FullName.Substring($root.Length + 1)
    $localNames = New-Object System.Collections.Generic.HashSet[string]
    for ($i = 0; $i -lt $lines.Length; $i++) {
        if ($lines[$i] -match '^\s*//') { continue }
        $d = $defRe.Match($lines[$i])
        if ($d.Success) {
            [void]$localNames.Add($d.Groups[1].Value)
            $defs.Add($rel + "`t" + ($i + 1) + "`t" + $d.Groups[1].Value)
        }
    }
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $line = $lines[$i]
        if ($line -match '^\s*//') { continue }
        if ($defRe.IsMatch($line)) { continue }
        $m = $callRe.Match($line)
        if (-not $m.Success) { continue }
        $name = $m.Groups[1].Value
        $encl = '<top-level>'
        for ($j = $i; $j -ge 0; $j--) {
            $e = $fnRe.Match($lines[$j])
            if ($e.Success) { $encl = $e.Groups[1].Value; break }
        }
        $kind = 'UNKNOWN'
        if ($line -match ('tensor::' + $name)) {
            $kind = 'SHARED'
            $sharedSites++
            [void]$sharedFiles.Add($rel)
            [void]$sharedFn.Add($rel + '::' + $encl)
        } elseif ($localNames.Contains($name)) {
            $kind = 'LOCAL_DEF'
            $localSites++
            [void]$localFiles.Add($rel)
        } else {
            $kind = 'UNKNOWN'
            $unknownSites++
            [void]$unknownFiles.Add($rel)
        }
        $rows.Add($rel + "`t" + ($i + 1) + "`t" + $name + "`t" + $kind + "`t" + $encl)
    }
}

$all = New-Object System.Collections.Generic.List[string]
$all.Add('# v2 conversion-entry inventory (read-only static scan, no build)')
$all.Add('# root=' + $root)
$all.Add('# scanned_rs_files=' + $files.Count)
$all.Add('# shared_call_sites=' + $sharedSites)
$all.Add('# local_def_call_sites=' + $localSites)
$all.Add('# unknown_call_sites=' + $unknownSites)
$all.Add('# shared_distinct_files=' + $sharedFiles.Count)
$all.Add('# local_def_distinct_files=' + $localFiles.Count)
$all.Add('# unknown_distinct_files=' + $unknownFiles.Count)
$all.Add('# shared_distinct_file::fn=' + $sharedFn.Count)
$all.Add('# local_definition_count=' + $defs.Count)
$all.Add('# local_files_with_both=' + (($localFiles | Where-Object { $sharedFiles.Contains($_) }).Count))
$all.Add('# --- local definitions of the three names ---')
foreach ($d in $defs) { $all.Add('#DEF' + "`t" + $d) }
$all.Add('# --- call sites ---')
foreach ($r in $rows) { $all.Add($r) }

Write-Output ('shared_sites=' + $sharedSites + ' local_sites=' + $localSites + ' unknown_sites=' + $unknownSites)
Write-Output ('shared_files=' + $sharedFiles.Count + ' local_files=' + $localFiles.Count + ' unknown_files=' + $unknownFiles.Count)
Write-Output ('defs=' + $defs.Count)
if ($Out -ne '') {
    [System.IO.File]::WriteAllText($Out, ($all -join "`n") + "`n", (New-Object System.Text.UTF8Encoding($false)))
    Write-Output ('WROTE_TSV=' + $Out)
}
if ($OutMd -ne '') {
    $md = New-Object System.Collections.Generic.List[string]
    $md.Add('- scanned_rs_files = ' + $files.Count)
    $md.Add('- shared_call_sites = ' + $sharedSites + '  (tensor::-qualified)')
    $md.Add('- local_def_call_sites = ' + $localSites + '  (unqualified, file defines same name)')
    $md.Add('- unknown_call_sites = ' + $unknownSites)
    $md.Add('- shared_distinct_files = ' + $sharedFiles.Count)
    $md.Add('- local_def_distinct_files = ' + $localFiles.Count)
    $md.Add('- files_with_both = ' + (($localFiles | Where-Object { $sharedFiles.Contains($_) }).Count))
    $md.Add('- local_definition_count = ' + $defs.Count)
    [System.IO.File]::WriteAllLines($OutMd, $md, (New-Object System.Text.UTF8Encoding($false)))
    Write-Output ('WROTE_MD=' + $OutMd)
}
