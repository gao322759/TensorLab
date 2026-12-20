# Build the reconcile/align table from char_convsites_v2.tsv (READ-ONLY on source).
# Adds a per-row "evidence" column = the verbatim source line at the recorded line number.
# Pure ASCII on purpose (PS 5.1 reads .ps1 as ANSI unless BOM).
param(
  [string]$InFile = 'char_convsites_v2.tsv',
  [string]$OutFile = 'char_convsites_align.tsv'
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$srcRoot = Join-Path $root 'third_party\runmat'
$inPath = Join-Path $here $InFile
$outPath = Join-Path $here $OutFile

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$lines = [System.IO.File]::ReadAllLines($inPath, [System.Text.Encoding]::UTF8)

$cache = @{}
$rows = New-Object System.Collections.ArrayList
$skipped = 0
foreach ($l in $lines) {
  if ($l.Length -eq 0) { continue }
  if ($l.StartsWith('#')) { continue }
  $f = $l.Split("`t")
  if ($f.Count -lt 5) { $skipped++; continue }
  $rel = $f[0]; $ln = $f[1]; $name = $f[2]; $cls = $f[3]; $fn = $f[4]
  if (-not $cache.ContainsKey($rel)) {
    $p = Join-Path $srcRoot $rel
    if (Test-Path -LiteralPath $p) {
      $cache[$rel] = [System.IO.File]::ReadAllLines($p, [System.Text.Encoding]::UTF8)
    } else {
      $cache[$rel] = $null
    }
  }
  $arr = $cache[$rel]
  $ev = '<SOURCE-MISSING>'
  if ($null -ne $arr) {
    $idx = 0
    $okIdx = [int]::TryParse($ln, [ref]$idx)
    if ($okIdx -and $idx -ge 1 -and $idx -le $arr.Count) {
      $ev = $arr[$idx - 1].Trim()
    } else {
      $ev = '<LINE-OUT-OF-RANGE total=' + $arr.Count + '>'
    }
  }
  $ev = $ev -replace "`t", ' '
  if ($ev.Length -gt 220) { $ev = $ev.Substring(0, 220) + '...' }
  $null = $rows.Add([pscustomobject]@{ File = $rel; Line = $ln; Name = $name; Class = $cls; Fn = $fn; Ev = $ev })
}

$sb = New-Object System.Text.StringBuilder
$null = $sb.Append('# reconcile align table: one row per recorded call site, evidence = verbatim source line' + "`n")
$null = $sb.Append('# columns: file <TAB> line <TAB> name <TAB> class <TAB> enclosing_fn <TAB> evidence_source_line' + "`n")
$null = $sb.Append('# source of rows: char_convsites_v2.tsv (unchanged); class re-used as-is, NOT re-derived' + "`n")
$null = $sb.Append('# rows=' + $rows.Count + ' skipped_malformed=' + $skipped + ' source_files_cached=' + $cache.Count + "`n")
foreach ($r in $rows) {
  $null = $sb.Append(($r.File + "`t" + $r.Line + "`t" + $r.Name + "`t" + $r.Class + "`t" + $r.Fn + "`t" + $r.Ev + "`n"))
}
[System.IO.File]::WriteAllText($outPath, $sb.ToString(), $utf8NoBom)

# ---- self-consistency + variant counts (all printed, none assumed) ----
$shared = @($rows | Where-Object { $_.Class -eq 'SHARED' })
$local  = @($rows | Where-Object { $_.Class -eq 'LOCAL_DEF' })
$unk    = @($rows | Where-Object { $_.Class -eq 'UNKNOWN' })
'ROWS total={0} SHARED={1} LOCAL_DEF={2} UNKNOWN={3} sum_check={4}' -f $rows.Count, $shared.Count, $local.Count, $unk.Count, ($shared.Count + $local.Count + $unk.Count)
foreach ($c in @('SHARED','LOCAL_DEF','UNKNOWN')) {
  $sel = @($rows | Where-Object { $_.Class -eq $c })
  $files = @($sel | ForEach-Object { $_.File } | Sort-Object -Unique)
  $ffn = @($sel | ForEach-Object { $_.File + '::' + $_.Name } | Sort-Object -Unique)
  $classes_seen = @($sel | ForEach-Object { $_.Class } | Sort-Object -Unique) -join ','
  'CLASS {0}: sites={1} distinct_files={2} distinct_file::fn={3}' -f $c, $sel.Count, $files.Count, $ffn.Count
}
# hypothesis probes for numeric-side numbers 425 / 187 / 182 / 183
'HYPO shared_plus_unknown_sites={0}' -f ($shared.Count + $unk.Count)
'HYPO shared_plus_unknown_files={0}' -f (@($rows | Where-Object { $_.Class -eq 'SHARED' -or $_.Class -eq 'UNKNOWN' } | ForEach-Object { $_.File } | Sort-Object -Unique).Count)
$sharedFiles = @($shared | ForEach-Object { $_.File } | Sort-Object -Unique)
$noEntry = @($sharedFiles | Where-Object { $_ -ne 'runmat-runtime\src\builtins\common\tensor.rs' })
'HYPO shared_files_excluding_entry_file={0}' -f $noEntry.Count
$sharedFilesWithDef = @($sharedFiles | Where-Object { $local | ForEach-Object { $_.File } | Sort-Object -Unique | ForEach-Object { $_ } })
'HYPO shared_distinct_files={0}' -f $sharedFiles.Count
# per-file class mix (for the 11 mixed files)
$byFile = @{}
foreach ($r in $rows) {
  if (-not $byFile.ContainsKey($r.File)) { $byFile[$r.File] = New-Object System.Collections.ArrayList }
  $null = $byFile[$r.File].Add($r.Class)
}
'MIXED_FILES (both SHARED and LOCAL_DEF present):'
foreach ($k in ($byFile.Keys | Sort-Object)) {
  $cs = $byFile[$k]
  $hasS = @($cs | Where-Object { $_ -eq 'SHARED' }).Count
  $hasL = @($cs | Where-Object { $_ -eq 'LOCAL_DEF' }).Count
  if ($hasS -gt 0 -and $hasL -gt 0) { '  {0} SHARED={1} LOCAL_DEF={2}' -f $k, $hasS, $hasL }
}
'LOCAL_ONLY_FILES:'
foreach ($k in ($byFile.Keys | Sort-Object)) {
  $cs = $byFile[$k]
  $hasS = @($cs | Where-Object { $_ -eq 'SHARED' }).Count
  $hasL = @($cs | Where-Object { $_ -eq 'LOCAL_DEF' }).Count
  if ($hasS -eq 0 -and $hasL -gt 0) { '  {0} LOCAL_DEF={1}' -f $k, $hasL }
}
'UNKNOWN_ROWS (every one, not sampled):'
foreach ($r in $unk) { '  {0}:{1} {2} in {3} :: {4}' -f $r.File, $r.Line, $r.Name, $r.Fn, $r.Ev }
'OUT=' + $outPath
$fi = Get-Item -LiteralPath $outPath
'OUT_BYTES=' + $fi.Length
'OUT_SHA256=' + (Get-FileHash -LiteralPath $outPath -Algorithm SHA256).Hash
