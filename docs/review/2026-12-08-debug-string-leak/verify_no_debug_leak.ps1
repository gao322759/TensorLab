# Machine verdict for TL-L5-DEBUG-STRING-LEAK: does any captured TL stdout/stderr byte stream
# contain a Rust Debug struct/eaum form ("Cell(CellArray { ... })", "Num(1.0)", "Tensor(Tensor {")?
# Files consumed: TL_<tag>_<case>.stdout.bin  (written by capture_tl_run.ps1, byte-exact).
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [string]$Dir = '',
    [string]$TsvName = 'verdict_debug_leak_20261208.tsv'
)
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($Dir)) { $Dir = $PSScriptRoot }
$utf8 = New-Object System.Text.UTF8Encoding($false)

# Debug-shape patterns: a CamelCase type name followed by a parenthesised payload with " { ",
# or a struct literal with internal field names, or storage enum markers.
$patterns = @(
    '[A-Z][A-Za-z0-9_]+\([A-Z][A-Za-z0-9_]+ \{',   # Cell(CellArray { ...
    '[A-Z][A-Za-z0-9_]+\([A-Z][A-Za-z0-9_]+\(',     # Tensor(Tensor(...) / nested variant
    '\b(Num|Bool|Int|Complex)\(-?[0-9]',            # Num(1.0) / Bool(true)
    'storage: (F64|F32|I64|I32|U8|C64|Logical)',    # internal storage enum
    'col_ptrs:|row_indices:|shape: \[[0-9]'         # internal field names
)

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta checked_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('tag' + "`t" + 'case' + "`t" + 'stream' + "`t" + 'bytes' + "`t" + 'debug_hits' + "`t" + 'first_match' + "`t" + 'verdict')

$files = Get-ChildItem -LiteralPath $Dir -Filter 'TL_*.bin' | Sort-Object Name
if ($files.Count -eq 0) { throw ('no TL_*.bin under ' + $Dir) }

foreach ($f in $files) {
    # name: TL_<tag>_<case>.stdout.bin  |  TL_<tag>_<case>.stderr.bin
    $n = $f.Name
    if ($n -notmatch '^TL_(.+)_(.+)\.(stdout|stderr)\.bin$') { continue }
    $tag = $Matches[1]; $case = $Matches[2]; $stream = $Matches[3]
    $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
    $text = $utf8.GetString($bytes)
    $hits = 0
    $first = ''
    foreach ($p in $patterns) {
        $m = [regex]::Matches($text, $p)
        if ($m.Count -gt 0) {
            $hits += $m.Count
            if ($first -eq '') { $first = $m[0].Value }
        }
    }
    $verdict = if ($hits -eq 0) { 'CLEAN' } else { 'DEBUG-LEAK' }
    $rows.Add($tag + "`t" + $case + "`t" + $stream + "`t" + $bytes.Length + "`t" + $hits + "`t" + $first + "`t" + $verdict)
}
[System.IO.File]::WriteAllLines((Join-Path $Dir $TsvName), $rows, $utf8)
$rows | ForEach-Object { $_ }
