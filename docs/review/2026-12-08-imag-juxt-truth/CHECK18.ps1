param(
    [Parameter(Mandatory=$true)][ValidateSet('gen','check','selftest')][string]$Mode,
    [string]$Tag = '',
    [string]$TruthTag = 'ALL_matlab'
)
# Machine-checkable verifier for the 18 imag-juxt probes.
# Modes:
#   gen      -> derive EXPECT.tsv from raw\<case>_r10.out.bin + raw\ALL_matlab.out.bin
#   check    -> assert raw\<case>_<Tag>.out.bin against EXPECT.tsv   (exit 1 on any FAIL)
#   selftest -> dual negative control: (a) r10-vs-r10 must yield exactly the 4 CHANGE
#               cases FAIL and 14 SAME cases PASS; (b) tampering 1 byte in one SAME
#               case must turn that case FAIL.
# Design rules baked in:
#   * ONE normalizer used for both TL and MATLAB output (same code path).
#   * EXPECT.tsv is generated, never hand-written.
#   * fail-closed: missing / unparsable MATLAB truth => ERROR (never SKIP).
#   * every row prints BOTH the table sha and the freshly recomputed source sha.
$Root  = $PSScriptRoot
$RawDir = Join-Path $Root 'raw'
$ExpFile = Join-Path $Root 'EXPECT.tsv'
$enc = New-Object Text.UTF8Encoding($false)

function Get-Sha([string]$p) { (Get-FileHash $p -Algorithm SHA256).Hash.ToLower() }

function Parse-Complex([string]$tok) {
    # Strip ALL bracket/brace chars anywhere, not via Trim*: a cell element prints as
    # "{[0.0000 - 2.0000i]}" and ends with '}', so TrimEnd(']') removes nothing and
    # EndsWith('i') is false -> the element was silently read as (0,0).
    $s = ($tok -replace '[\[\]{}]', '').Trim()
    $isImag = $false
    if ($s.EndsWith('i')) { $isImag = $true; $s = $s.Substring(0, $s.Length - 1) }
    # @() is mandatory: a single-match pipeline unrolls to a plain string, and
    # indexing a string yields a CHAR -> [double]'1' == 49. That bug silently
    # produced wrong "truth" values on the first run of -Mode gen.
    $nums = @([regex]::Matches($s, '[-+]?[0-9]*\.?[0-9]+(?:[eE][-+]?[0-9]+)?') | ForEach-Object { $_.Value })
    $re = 0.0; $im = 0.0
    if ($isImag) {
        if ($nums.Count -eq 0) { $re = 0.0; $im = 1.0 }
        elseif ($nums.Count -eq 1) { $im = [double]$nums[0] }
        else { $re = [double]$nums[0]; $im = [double]$nums[1] }
    } else {
        if ($nums.Count -ge 1) { $re = [double]$nums[0] }
    }
    [pscustomobject]@{ re = $re; im = $im }
}

function Normalize-Output([string]$text) {
    $lines = @($text -split "`r?`n" | Where-Object { $_.Trim() -ne '' })
    if ($lines.Count -lt 3) { throw "unparsable output (only $($lines.Count) non-empty lines)" }
    $cls  = $lines[1].Trim()
    $size = ([regex]::Matches($lines[2], '[0-9]+') | ForEach-Object { $_.Value }) -join 'x'
    $valText = ($lines[3..($lines.Count - 1)] -join ' ')
    $valText = $valText -replace '\s*([-+])\s+', '$1'
    $tokList = @($valText -split '\s+' | Where-Object { $_ -ne '' })
    $vals = @($tokList | ForEach-Object { Parse-Complex $_ })
    [pscustomobject]@{ cls = $cls; size = $size; vals = $vals }
}

function Compare-Normalized($a, $b) {
    if ($a.cls -ne $b.cls) { return "class: $($a.cls) vs $($b.cls)" }
    if ($a.size -ne $b.size) { return "size: $($a.size) vs $($b.size)" }
    if ($a.vals.Count -ne $b.vals.Count) { return "nvals: $($a.vals.Count) vs $($b.vals.Count)" }
    for ($i = 0; $i -lt $a.vals.Count; $i++) {
        $d1 = [Math]::Abs($a.vals[$i].re - $b.vals[$i].re)
        $d2 = [Math]::Abs($a.vals[$i].im - $b.vals[$i].im)
        $s1 = [Math]::Max(1.0, [Math]::Abs($b.vals[$i].re))
        $s2 = [Math]::Max(1.0, [Math]::Abs($b.vals[$i].im))
        if (($d1 / $s1) -gt 1e-9 -or ($d2 / $s2) -gt 1e-9) {
            return ("elem$i`: ({0},{1}) vs ({2},{3})" -f $a.vals[$i].re, $a.vals[$i].im, $b.vals[$i].re, $b.vals[$i].im)
        }
    }
    return $null
}

# --- MATLAB truth (normalized once, reuse for every CHANGE case) ---
$truthPath = Join-Path $RawDir "$TruthTag.out.bin"
if (-not (Test-Path $truthPath)) { Write-Output "ERROR: missing MATLAB truth $truthPath"; exit 2 }
$truthText = [IO.File]::ReadAllText($truthPath, $enc)
$truthBlocks = @{}
$cur = $null; $buf = @()
foreach ($ln in ($truthText -split "`r?`n")) {
    if ($ln -match '^CASE:(\S+)') {
        if ($cur) { $truthBlocks[$cur] = ($buf -join "`n") }
        $cur = $Matches[1]; $buf = @($ln)
    } elseif ($cur) { $buf += $ln }
}
if ($cur) { $truthBlocks[$cur] = ($buf -join "`n") }

$cases = @(Get-ChildItem (Join-Path $Root 'cases') -Filter *.m | Sort-Object Name | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_.Name) })

if ($Mode -eq 'gen') {
    $rows = @("case`tshaR10`tmode`tmlclass`tmlsize`tmlvals")
    foreach ($c in $cases) {
        $r10 = Join-Path $RawDir "$($c)_r10.out.bin"
        if (-not (Test-Path $r10)) { Write-Output "ERROR: missing $r10"; exit 2 }
        if (-not $truthBlocks.ContainsKey($c)) { Write-Output "ERROR: no MATLAB truth for $c"; exit 2 }
        $tl = Normalize-Output ([IO.File]::ReadAllText($r10, $enc))
        $ml = Normalize-Output $truthBlocks[$c]
        $diff = Compare-Normalized $tl $ml
        # NOTE: never name this $mode -- PowerShell is case-insensitive and it would
        # collide with the -Mode parameter (ValidateSet rejects 'SAME'/'CHANGE').
        $rowMode = if ($null -eq $diff) { 'SAME' } else { 'CHANGE' }
        $vals = (@($ml.vals | ForEach-Object { "{0},{1}" -f $_.re, $_.im }) -join ';')
        $rows += ("{0}`t{1}`t{2}`t{3}`t{4}`t{5}" -f $c, (Get-Sha $r10), $rowMode, $ml.cls, $ml.size, $vals)
    }
    [IO.File]::WriteAllText($ExpFile, ($rows -join "`n") + "`n", $enc)
    # --- guard table: 4 out-of-matrix cases, no spacing semantics may change there ---
    $gdir = Join-Path $Root 'cases-guard'
    $guardCases = @()
    if (Test-Path $gdir) {
        $guardCases = @(Get-ChildItem $gdir -Filter *.m | Sort-Object Name | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_.Name) })
    }
    $grows = @("case`tshaR10")
    foreach ($gc in $guardCases) {
        $gp = Join-Path $gdir "$($gc).r10.out.bin"
        if (-not (Test-Path $gp)) { Write-Output "ERROR: missing guard baseline $gp"; exit 2 }
        $grows += ("{0}`t{1}" -f $gc, (Get-Sha $gp))
    }
    [IO.File]::WriteAllText((Join-Path $Root 'EXPECT-GUARD.tsv'), ($grows -join "`n") + "`n", $enc)
    Write-Output "GEN_GUARD cases=$($guardCases.Count) -> EXPECT-GUARD.tsv"
    Write-Output "GEN_OK cases=$($cases.Count) change=$(@($rows | Select-Object -Skip 1 | Where-Object { ($_ -split "`t")[2] -eq 'CHANGE' }).Count) same=$(@($rows | Select-Object -Skip 1 | Where-Object { ($_ -split "`t")[2] -eq 'SAME' }).Count)"
    exit 0
}

if (-not (Test-Path $ExpFile)) { Write-Output "ERROR: missing EXPECT.tsv (run -Mode gen)"; exit 2 }
$exp = @{}
foreach ($ln in ([IO.File]::ReadAllText($ExpFile, $enc) -split "`r?`n")) {
    if ($ln -eq '' -or $ln.StartsWith('case' + [char]9)) { continue }
    $f = $ln -split "`t"
    $exp[$f[0]] = [pscustomobject]@{ sha = $f[1]; mode = $f[2]; cls = $f[3]; size = $f[4]; vals = $f[5] }
}

function Invoke-Check([string]$tag) {
    $results = @()
    foreach ($c in $cases) {
        if (-not $exp.ContainsKey($c)) { $results += [pscustomobject]@{ case = $c; verdict = 'ERROR'; why = 'not in EXPECT.tsv' }; continue }
        $e = $exp[$c]
        $p = Join-Path $RawDir "$($c)_$tag.out.bin"
        if (-not (Test-Path $p)) { $results += [pscustomobject]@{ case = $c; verdict = 'ERROR'; why = "missing $p" }; continue }
        $shaNow = Get-Sha $p
        if ($e.mode -eq 'SAME') {
            if ($shaNow -eq $e.sha) { $results += [pscustomobject]@{ case = $c; verdict = 'PASS'; why = 'sha identical' } }
            else { $results += [pscustomobject]@{ case = $c; verdict = 'FAIL'; why = "sha changed ($($e.sha.Substring(0,8)) -> $($shaNow.Substring(0,8)))" } }
            continue
        }
        # CHANGE: sha must differ AND normalized must equal MATLAB truth
        if ($shaNow -eq $e.sha) { $results += [pscustomobject]@{ case = $c; verdict = 'FAIL'; why = 'sha unchanged (expected change)' }; continue }
        if (-not $truthBlocks.ContainsKey($c)) { $results += [pscustomobject]@{ case = $c; verdict = 'ERROR'; why = 'no MATLAB truth' }; continue }
        try { $now = Normalize-Output ([IO.File]::ReadAllText($p, $enc)) }
        catch { $results += [pscustomobject]@{ case = $c; verdict = 'ERROR'; why = "unparsable: $($_.Exception.Message)" }; continue }
        try { $ml = Normalize-Output $truthBlocks[$c] }
        catch { $results += [pscustomobject]@{ case = $c; verdict = 'ERROR'; why = 'MATLAB truth unparsable' }; continue }
        $d = Compare-Normalized $now $ml
        if ($null -eq $d) { $results += [pscustomobject]@{ case = $c; verdict = 'PASS'; why = 'matches MATLAB truth' } }
        else { $results += [pscustomobject]@{ case = $c; verdict = 'FAIL'; why = $d } }
    }
    $results
}

$res = Invoke-Check $Tag
# two columns per row: sha recorded in EXPECT.tsv  vs  sha recomputed from the file now
$res | ForEach-Object {
    $tSha = if ($exp.ContainsKey($_.case)) { $exp[$_.case].sha } else { '-' }
    $np = Join-Path $RawDir "$($_.case)_$Tag.out.bin"
    $nSha = if (Test-Path $np) { Get-Sha $np } else { '-' }
    "{0}`t{1}`tshaTable={2}`tshaNow={3}`t{4}" -f $_.case, $_.verdict, $tSha, $nSha, $_.why
}
$fail = @($res | Where-Object { $_.verdict -ne 'PASS' }).Count
Write-Output "SUMMARY tag=$Tag total=$($res.Count) pass=$($res.Count - $fail) fail_or_error=$fail"

# --- guard assertions (out-of-matrix cases must stay byte-identical) ---
$gExpFile = Join-Path $Root 'EXPECT-GUARD.tsv'
$guardFail = 0
if (Test-Path $gExpFile) {
    $gdir = Join-Path $Root 'cases-guard'
    foreach ($ln in ([IO.File]::ReadAllText($gExpFile, $enc) -split "`r?`n")) {
        if ($ln -eq '' -or $ln.StartsWith('case' + [char]9)) { continue }
        $f = $ln -split "`t"
        $gp = Join-Path $gdir "$($f[0]).$Tag.out.bin"
        if (-not (Test-Path $gp)) { Write-Output "GUARD`t$($f[0])`tERROR`tmissing $gp"; $guardFail++; continue }
        $gn = Get-Sha $gp
        if ($gn -eq $f[1]) { Write-Output "GUARD`t$($f[0])`tPASS`tsha identical" }
        else { Write-Output "GUARD`t$($f[0])`tFAIL`tsha changed ($($f[1].Substring(0,8)) -> $($gn.Substring(0,8)))"; $guardFail++ }
    }
    Write-Output "GUARD_SUMMARY tag=$Tag fail=$guardFail"
    $fail += $guardFail
} else { Write-Output 'GUARD_SUMMARY=SKIPPED (no EXPECT-GUARD.tsv)' }

if ($Mode -eq 'selftest') {
    # (a) r10-vs-r10: SAME must all PASS, CHANGE must all FAIL
    $expectFail = @($exp.Keys | Where-Object { $exp[$_].mode -eq 'CHANGE' } | Sort-Object)
    $actualFail = @($res | Where-Object { $_.verdict -ne 'PASS' } | ForEach-Object { $_.case } | Sort-Object)
    $a = (($expectFail -join ',') -eq ($actualFail -join ','))
    Write-Output "SELFTEST_A_change_set_matches=$a  expect=[$($expectFail -join ',')] actual=[$($actualFail -join ',')]"
    # (b) tamper exactly ONE SAME case by 1 byte -> that case must FAIL, everything
    #     else must keep its verdict (so total FAIL = CHANGE count + 1).
    $victim = @($exp.Keys | Where-Object { $exp[$_].mode -eq 'SAME' } | Sort-Object)[0]
    $tmpTag = 'tamper'
    foreach ($c in $cases) {
        Copy-Item (Join-Path $RawDir "$($c)_r10.out.bin") (Join-Path $RawDir "$($c)_$tmpTag.out.bin") -Force
    }
    $vt = Join-Path $RawDir "$($victim)_$tmpTag.out.bin"
    $all = [IO.File]::ReadAllBytes($vt)
    $all[0] = $all[0] -bxor 0xFF
    [IO.File]::WriteAllBytes($vt, $all)
    $r2 = Invoke-Check $tmpTag
    $v2 = $r2 | Where-Object { $_.case -eq $victim }
    $fail2 = @($r2 | Where-Object { $_.verdict -ne 'PASS' }).Count
    $expectFail2 = $expectFail.Count + 1
    $b = ($v2.verdict -ne 'PASS') -and ($fail2 -eq $expectFail2)
    Write-Output "SELFTEST_B_victim=$victim  verdict=$($v2.verdict)  why=$($v2.why)  fail_total=$fail2 (expect $expectFail2)  tampered_copy=raw\${victim}_$tmpTag.out.bin"
    Write-Output "SELFTEST_B_tamper_turns_FAIL=$b"
    if ($a -and $b) { Write-Output 'SELFTEST_RESULT=PASS'; exit 0 } else { Write-Output 'SELFTEST_RESULT=FAIL'; exit 1 }
}

if ($fail -gt 0) { exit 1 } else { exit 0 }
