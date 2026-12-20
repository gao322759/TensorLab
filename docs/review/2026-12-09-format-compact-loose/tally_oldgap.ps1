# Replica of the PRE-FIX gap accounting inside verify_post.ps1, kept only to document what the
# old ruler said on the same captured bins. The old file itself was overwritten in place (no git in
# this workspace), so its exact bytes are not recoverable; this script re-states ONLY the defective
# counting rule, byte-for-byte as it was:
#     $k = $lead + 1
#     while ($k -lt $lines.Length -and $lines[$k] -eq '') { $gap++; $k++ }
# i.e. trailing blank lines are counted into gap as well, so a single-content-line output reports
# gap=1 out of the SAME trailing newline that trail already counted.
# Everything else (region extraction, verdict order, scalar gap exemption) is unchanged.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$Tag
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Get-Region([string]$text, [string]$marker) {
    $b = '===BEGIN ' + $marker + '==='
    $e = '===END ' + $marker + '==='
    $i = $text.IndexOf($b)
    if ($i -lt 0) { return $null }
    $start = $i + $b.Length
    $j = $text.IndexOf($e, $start)
    if ($j -lt 0) { return $null }
    return $text.Substring($start, $j - $start)
}

function Split-Lines([string]$body, [bool]$stripMarkerNewline) {
    $t = $body -replace "`r`n", "`n"
    if ($stripMarkerNewline -and $t.StartsWith("`n")) { $t = $t.Substring(1) }
    if ($t.EndsWith("`n")) { $t = $t.Substring(0, $t.Length - 1) }
    return ,$t.Split("`n")
}

function Tally-Old([string]$body, [bool]$stripMarkerNewline) {
    $lines = Split-Lines $body $stripMarkerNewline
    $lead = 0
    while ($lead -lt $lines.Length -and $lines[$lead] -eq '') { $lead++ }
    $gap = 0
    if ($lead -lt $lines.Length) {
        $k = $lead + 1
        while ($k -lt $lines.Length -and $lines[$k] -eq '') { $gap++; $k++ }
    }
    $trail = 0
    $m = $lines.Length - 1
    while ($m -ge 0 -and $lines[$m] -eq '') { $trail++; $m-- }
    return [pscustomobject]@{ Lead = $lead; Gap = $gap; Trail = $trail; Text = ($body -replace "`r`n", "`n") }
}

$blockCases = @('s02_mat2', 's04_row', 's07_two_blocks')
$scalarCases = @('s01_scalar', 's03_pi', 's05_tiny', 's06_assign')
$cases = @('s01_scalar', 's02_mat2', 's03_pi', 's04_row', 's05_tiny', 's06_assign', 's07_two_blocks')
$matlab = @{
    loose   = [System.IO.File]::ReadAllText((Join-Path $here 'MATLAB_fmt_loose_driver.stdout.bin'))
    compact = [System.IO.File]::ReadAllText((Join-Path $here 'MATLAB_fmt_compact_driver.stdout.bin'))
}
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta ruler=OLD_GAP_RULE tag=' + $Tag)
$rows.Add('#meta checked_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('case' + "`t" + 'mode' + "`t" + 'tl_lead' + "`t" + 'tl_gap' + "`t" + 'tl_trail' + "`t" + 'matlab_lead' + "`t" + 'matlab_gap' + "`t" + 'matlab_trail' + "`t" + 'old_verdict')
$pass = 0; $notJudged = 0; $fail = 0
foreach ($c in $cases) {
    $tl = @{}
    foreach ($m in @('m0', 'mc', 'ml')) {
        $p = Join-Path $here ('TL_' + $Tag + '_' + $m + '_' + $c + '.stdout.bin')
        if (-not (Test-Path $p)) { throw ('missing TL bin: ' + $p) }
        $tl[$m] = Tally-Old ([System.IO.File]::ReadAllText($p)) $false
    }
    $mb = Tally-Old (Get-Region $matlab['loose'] $c) $true
    $mcp = Tally-Old (Get-Region $matlab['compact'] $c) $true
    foreach ($pair in @(@('m0', $mb, 'loose'), @('ml', $mb, 'loose'), @('mc', $mcp, 'compact'))) {
        $key = $pair[0]; $ref = $pair[1]; $modeName = $pair[2]
        $verdict = 'MATCH_JUDGED'
        if ($tl[$key].Lead -ne $ref.Lead) { $verdict = 'FAIL_LEAD' }
        elseif ($tl[$key].Trail -ne $ref.Trail) { $verdict = 'FAIL_TRAIL' }
        $gapExempt = ($modeName -eq 'loose') -and ($scalarCases -contains $c)
        if ($gapExempt -and $tl[$key].Gap -ne $ref.Gap) {
            if ($verdict -eq 'MATCH_JUDGED') { $verdict = 'GAP_NOT_JUDGED' }
        } elseif (-not $gapExempt -and $tl[$key].Gap -ne $ref.Gap) {
            if ($verdict -eq 'MATCH_JUDGED') { $verdict = 'FAIL_GAP' }
        }
        if ($verdict -eq 'MATCH_JUDGED') { $pass++ } elseif ($verdict -eq 'GAP_NOT_JUDGED') { $notJudged++ } else { $fail++ }
        $rows.Add($c + "`t" + $modeName + '(' + $key + ')' + "`t" + $tl[$key].Lead + "`t" + $tl[$key].Gap + "`t" + $tl[$key].Trail + "`t" + $ref.Lead + "`t" + $ref.Gap + "`t" + $ref.Trail + "`t" + $verdict)
    }
}
$rows.Add('SUMMARY_OLD judged_pass=' + $pass + '  not_judged=' + $notJudged + '  fail=' + $fail)
$rows.Add('DENOMINATOR_OLD rows=' + ($pass + $notJudged + $fail))
$out = Join-Path $here ('fmt_oldgap_replay_' + $Tag + '.tsv')
[System.IO.File]::WriteAllLines($out, $rows, $utf8)
$rows | ForEach-Object { $_ }
$fi = Get-Item -LiteralPath $PSCommandPath
Write-Output ('RULE_SCRIPT=' + $PSCommandPath + '  bytes=' + $fi.Length + '  sha256=' + (Get-FileHash -LiteralPath $PSCommandPath -Algorithm SHA256).Hash)
Write-Output ('WROTE=' + $out)
