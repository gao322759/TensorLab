# Post-hoc analysis of the v1 verdict run: for every case, list the EXACT differing
# segments between before/after captures, and answer one question per case:
#     are all differing lines confined to the wall-clock timing line "[VM <n> ms]"?
# This does not re-run anything; it reads the .bin files written by verify_index_overrun.ps1.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [string]$Tag = '20261208_1958',
    [string]$OutTsv = ''
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutTsv)) { $OutTsv = Join-Path $here ('index_overrun_diff_analysis_v2_' + $Tag + '.tsv') }
$utf8 = New-Object System.Text.UTF8Encoding($false)

$cases = @('o1_scalar_x2','o2_scalar_x12','o6_scalar_x22','o3_scalar_x0','o4_scalar_x11','o5_scalar_xend','c1_canary_legal')

function Show-Bytes([byte[]]$b) {
    if ($null -eq $b) { return '<missing>' }
    $s = [System.Text.Encoding]::UTF8.GetString($b)
    return ($s -replace "`r",'<CR>' -replace "`n",'<LF>')
}

# Split into lines keeping terminators, so we can compare line by line.
function Get-Lines([byte[]]$b) {
    $res = New-Object System.Collections.Generic.List[string]
    if ($null -eq $b -or $b.Length -eq 0) { return ,$res.ToArray() }
    $start = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($b[$i] -eq 10) {
            $len = $i - $start + 1
            $seg = New-Object byte[] $len
            [Array]::Copy($b, $start, $seg, 0, $len)
            $res.Add([System.Text.Encoding]::UTF8.GetString($seg))
            $start = $i + 1
        }
    }
    if ($start -lt $b.Length) {
        $len = $b.Length - $start
        $seg = New-Object byte[] $len
        [Array]::Copy($b, $start, $seg, 0, $len)
        $res.Add([System.Text.Encoding]::UTF8.GetString($seg))
    }
    # NOTE: `,$res.ToArray()` is required. A one-element List is unrolled by PowerShell into a
    # bare String, so $bl[0] would return a char and two different single-line streams would
    # compare equal (that bug caused a false "differing=0" in the first analysis run).
    return ,$res.ToArray()
}

$timing = '^\[VM [0-9.]+ ms\]\r?\n$'

$log = New-Object System.Collections.Generic.List[string]
$log.Add('#meta analyzed_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$log.Add('#meta tag=' + $Tag)
$log.Add('#meta timing_pattern=' + $timing)
$log.Add('case' + "`t" + 'stream' + "`t" + 'before_lines' + "`t" + 'after_lines' + "`t" + 'differing_lines' + "`t" + 'diff_confined_to_timing' + "`t" + 'before_seg' + "`t" + 'after_seg')

foreach ($c in $cases) {
    foreach ($stream in @('stdout','stderr')) {
        $bp = Join-Path $here ('TL_' + $Tag + '_before_' + $c + '.' + $stream + '.bin')
        $ap = Join-Path $here ('TL_' + $Tag + '_after_' + $c + '.' + $stream + '.bin')
        if (-not (Test-Path $bp)) { throw ('missing ' + $bp) }
        if (-not (Test-Path $ap)) { throw ('missing ' + $ap) }
        $bl = Get-Lines ([System.IO.File]::ReadAllBytes($bp))
        $al = Get-Lines ([System.IO.File]::ReadAllBytes($ap))
        $diffIdx = New-Object System.Collections.Generic.List[int]
        $n = [math]::Max($bl.Count, $al.Count)
        $segs = New-Object System.Collections.Generic.List[string]
        for ($i = 0; $i -lt $n; $i++) {
            $x = ''
            if ($i -lt $bl.Count) { $x = $bl[$i] }
            $y = ''
            if ($i -lt $al.Count) { $y = $al[$i] }
            if ($x -ne $y) {
                $diffIdx.Add($i)
                $segs.Add('L' + $i + ' before=' + (Show-Bytes ([System.Text.Encoding]::UTF8.GetBytes($x))) + ' | after=' + (Show-Bytes ([System.Text.Encoding]::UTF8.GetBytes($y))))
            }
        }
        $onlyTiming = 'NA'
        if ($diffIdx.Count -gt 0) {
            $onlyTiming = 'True'
            foreach ($i in $diffIdx) {
                $isTiming = $false
                if ($i -lt $bl.Count) { if ($bl[$i] -match $timing) { $isTiming = $true } }
                if (-not $isTiming) {
                    if ($i -lt $al.Count) { if ($al[$i] -match $timing) { $isTiming = $true } }
                }
                if (-not $isTiming) { $onlyTiming = 'False' }
            }
        }
        $segTxt = ''
        if ($segs.Count -gt 0) { $segTxt = ($segs -join ' ;; ') }
        $log.Add($c + "`t" + $stream + "`t" + $bl.Count + "`t" + $al.Count + "`t" + $diffIdx.Count + "`t" + $onlyTiming + "`t" + $segTxt)
        ($c + ' [' + $stream + ']  lines ' + $bl.Count + '->' + $al.Count + '  differing=' + $diffIdx.Count + '  confined_to_timing=' + $onlyTiming)
        foreach ($s in $segs) { ('      ' + $s) }
    }
}
[System.IO.File]::WriteAllLines($OutTsv, $log, $utf8)
('tsv=' + $OutTsv)
