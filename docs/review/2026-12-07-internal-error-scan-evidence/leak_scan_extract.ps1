# Reproducible extractor for the internal-error-leak scan (ASCII only on purpose:
# PowerShell 5.1 reads UTF-8-without-BOM scripts as ANSI, so no non-ASCII literals here).
#
# Usage:  powershell -NoProfile -ExecutionPolicy Bypass -File leak_scan_extract.ps1 [-OutDir <dir>]
# Project root is derived from this script location: <root>\docs\review\<evidence-dir>\this.ps1
param([string]$OutDir = '')

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Get-Item $scriptDir).Parent.Parent.Parent.FullName
if ([string]::IsNullOrWhiteSpace($OutDir)) { $OutDir = Join-Path $env:TEMP 'tl-leak-scan' }
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir | Out-Null }

$reports = @()
$reports += Get-ChildItem (Join-Path $root 'docs') -Recurse -Filter '*.md' -File -ErrorAction SilentlyContinue
$reports += Get-ChildItem (Join-Path $root 'target\tmp-classify') -Recurse -Filter '*.md' -File -ErrorAction SilentlyContinue
$reports += Get-ChildItem (Join-Path $root 'target\toolbox-tests') -Recurse -Filter '*.md' -File -ErrorAction SilentlyContinue

$rows = New-Object System.Collections.ArrayList
$stats = New-Object System.Collections.ArrayList
$rowRe = '^\| `([A-Za-z0-9_]+)-(normal|boundary|abnormal)-(\d+)` \|'

foreach ($f in $reports) {
    $lines = [System.IO.File]::ReadAllLines($f.FullName, [System.Text.Encoding]::UTF8)
    $n = 0
    foreach ($ln in $lines) {
        if ($ln -match $rowRe) {
            $parts = $ln -split '\|'
            # 9 fields means no '|' inside any cell: (empty)|id|kind|code|TL|ML|verdict|detail|(empty)
            if ($parts.Count -eq 9) {
                $tl = $parts[4].Trim()
                if ($tl.StartsWith('error:')) {
                    $fn = $matches[1]; $kind = $matches[2]; $seq = $matches[3]
                    [void]$rows.Add([pscustomobject]@{
                        fn = $fn; id = "$fn-$kind-$seq"; kind = $kind; tl = $tl
                        src = $f.FullName.Replace($root + '\', '')
                    })
                    $n++
                }
            }
        }
    }
    if ($n -gt 0) {
        [void]$stats.Add([pscustomobject]@{
            file = $f.FullName.Replace($root + '\', '')
            kb = [math]::Round($f.Length / 1KB, 1)
            mtime = $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm')
            tlErrRows = $n
        })
    }
}

function Get-LeakTypes([string]$tl) {
    $t = @()
    $m = $tl -replace '^error:\s*', ''
    if ($m -match '(LogicalArray|CharArray|StringArray|StructValue|CellArray|Tensor|SparseTensor|GpuTensorHandle|IntegerStorage)\s*\(') { $t += '1-RustDebug' }
    if ($m -match 'Vec<|Option<|Result<|Some\(|None\b') { $t += '1-RustDebug' }
    if ($m -match 'runmat_|third_party|\.rs:\d+|\bcrates/') { $t += '2-InternalPath' }
    if ($m -match 'TODO|FIXME|not supported yet|unimplemented|Internal error|panic') { $t += '3-Placeholder' }
    $pairs = @(@('\(', '\)'), @('\{', '\}'), @('\[', '\]'))
    foreach ($p in $pairs) {
        if (([regex]::Matches($m, $p[0])).Count -ne ([regex]::Matches($m, $p[1])).Count) { $t += '4-Truncated' }
    }
    return ($t | Select-Object -Unique)
}

$leaky = @()
foreach ($r in $rows) {
    $ty = Get-LeakTypes $r.tl
    if ($ty.Count -gt 0) {
        $leaky += [pscustomobject]@{
            fn = $r.fn; id = $r.id; kind = $r.kind; types = ($ty -join '+')
            msg = $r.tl.Substring(0, [Math]::Min(200, $r.tl.Length)); src = $r.src
        }
    }
}

$rows | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutDir 'leak-scan-raw.csv')
$leaky | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutDir 'leak-scan-leaky.csv')
$stats | Sort-Object mtime -Descending | ConvertTo-Json -Depth 3 | Set-Content -Encoding UTF8 (Join-Path $OutDir 'leak-scan-sources.json')

"tlErrorRows=$($rows.Count) uniqueFn=$(($rows | Select-Object -ExpandProperty fn -Unique).Count) reports=$($stats.Count) leakyRows=$($leaky.Count)"
