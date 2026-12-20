# ASCII-only. Builds the G6 rule-R patch VARIANT B for times.rs (scalar path + tensor path, two points).
# A = :945-951 only (does NOT fix P7: P7 goes through :724, see G6-PATH-DECISION.md).
# B = :724 (inline four-term product inside scalar_times_value) + :945-951 + the two helpers.
# Proves by BYTES that :726 (the pure-real branch N5/N8 depend on) is untouched in the patched copy.
# Writes only into the unit dir + %TEMP%. NOT APPLIED.
$ErrorActionPreference = 'Stop'
$unit = $PSScriptRoot
$repo = Split-Path (Split-Path (Split-Path $unit -Parent) -Parent) -Parent
$git = 'C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe'
$rel = 'third_party/runmat/runmat-runtime/src/builtins/math/elementwise/times.rs'
$src = Join-Path $repo ($rel -replace '/', '\')
$line726Pre = Join-Path $unit 'times_726_pre.txt'
$patchOut = Join-Path $unit 'patch\times-724-946-R-B.diff'
New-Item -ItemType Directory -Force -Path (Split-Path $patchOut -Parent) | Out-Null

$origBytes = [System.IO.File]::ReadAllBytes($src)
$text = [System.Text.Encoding]::UTF8.GetString($origBytes)
$wholeSha = (Get-FileHash $src -Algorithm SHA256).Hash
Write-Output ("SOURCE|BYTES={0}|SHA={1}" -f $origBytes.Length, $wholeSha)

$oldScalar = @(
    '    if ai != 0.0 || bi != 0.0 {'
    '        return Some(Value::Complex(ar * br - ai * bi, ar * bi + ai * br));'
    '    }'
    '    Some(Value::Num(ar * br))'
) -join "`n"
$newScalar = @(
    '    if ai != 0.0 || bi != 0.0 {'
    '        if (ar == 0.0 && ai == 0.0) || (br == 0.0 && bi == 0.0) {'
    '            return Some(Value::Complex(ar * br - ai * bi, ar * bi + ai * br));'
    '        }'
    '        return Some(Value::Complex('
    '            g6_prod(ar, br) - g6_prod(ai, bi),'
    '            g6_prod(ar, bi) + g6_prod(ai, br),'
    '        ));'
    '    }'
    '    Some(Value::Num(ar * br))'
) -join "`n"

$oldF64 = @(
    'fn multiply_complex_f64(lhs: (f64, f64), rhs: (f64, f64)) -> (f64, f64) {'
    '    (lhs.0 * rhs.0 - lhs.1 * rhs.1, lhs.0 * rhs.1 + lhs.1 * rhs.0)'
    '}'
) -join "`n"
$newF64 = @(
    'fn multiply_complex_f64(lhs: (f64, f64), rhs: (f64, f64)) -> (f64, f64) {'
    '    if (lhs.0 == 0.0 && lhs.1 == 0.0) || (rhs.0 == 0.0 && rhs.1 == 0.0) {'
    '        return (lhs.0 * rhs.0 - lhs.1 * rhs.1, lhs.0 * rhs.1 + lhs.1 * rhs.0);'
    '    }'
    '    ('
    '        g6_prod(lhs.0, rhs.0) - g6_prod(lhs.1, rhs.1),'
    '        g6_prod(lhs.0, rhs.1) + g6_prod(lhs.1, rhs.0),'
    '    )'
    '}'
) -join "`n"

$oldF32 = @(
    'fn multiply_complex_f32(lhs: (f32, f32), rhs: (f32, f32)) -> (f32, f32) {'
    '    (lhs.0 * rhs.0 - lhs.1 * rhs.1, lhs.0 * rhs.1 + lhs.1 * rhs.0)'
    '}'
) -join "`n"
$newF32 = @(
    'fn multiply_complex_f32(lhs: (f32, f32), rhs: (f32, f32)) -> (f32, f32) {'
    '    if (lhs.0 == 0.0 && lhs.1 == 0.0) || (rhs.0 == 0.0 && rhs.1 == 0.0) {'
    '        return (lhs.0 * rhs.0 - lhs.1 * rhs.1, lhs.0 * rhs.1 + lhs.1 * rhs.0);'
    '    }'
    '    ('
    '        g6_prod_f32(lhs.0, rhs.0) - g6_prod_f32(lhs.1, rhs.1),'
    '        g6_prod_f32(lhs.0, rhs.1) + g6_prod_f32(lhs.1, rhs.0),'
    '    )'
    '}'
    ''
    '// G6 rule R (evidence-backed revision, see G6-UNIFIED-RULE-DESIGN.md / G6-PATH-DECISION.md)'
    '// P(x,y) = 0 iff exactly one side is an exact zero and the other side is +/-Inf'
    '// NaN is NOT absorbed (0*NaN stays NaN); the guards above close the gate when either operand'
    '// is exactly (0,0); Inf-Inf inside the subtraction is untouched (another mechanism).'
    'fn g6_prod(x: f64, y: f64) -> f64 {'
    '    if (x == 0.0 && y.is_infinite()) || (y == 0.0 && x.is_infinite()) {'
    '        0.0'
    '    } else {'
    '        x * y'
    '    }'
    '}'
    ''
    'fn g6_prod_f32(x: f32, y: f32) -> f32 {'
    '    if (x == 0.0 && y.is_infinite()) || (y == 0.0 && x.is_infinite()) {'
    '        0.0'
    '    } else {'
    '        x * y'
    '    }'
    '}'
) -join "`n"

foreach ($pair in @(@('scalar', $oldScalar), @('f64', $oldF64), @('f32', $oldF32))) {
    $name = $pair[0]; $anchor = $pair[1]
    $cnt = ([regex]::Matches($text, [regex]::Escape($anchor))).Count
    Write-Output ("ANCHOR|{0}|OCCURRENCES={1}" -f $name, $cnt)
    if ($cnt -ne 1) { Write-Output ("ABORT|ANCHOR_{0}_NOT_UNIQUE" -f $name.ToUpper()); exit 1 }
}

# replace the narrow interior first, then the f32 block (it carries the helpers), then the f64 block
$mod = $text.Replace($oldScalar, $newScalar)
$mod = $mod.Replace($oldF32, $newF32)
$mod = $mod.Replace($oldF64, $newF64)
if ($mod -eq $text) { Write-Output 'ABORT|NO_CHANGE'; exit 1 }
Write-Output ("MOD_NEW_BYTES={0}" -f [System.Text.Encoding]::UTF8.GetByteCount($mod))

$tmp = Join-Path $env:TEMP ('g6b_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'orig') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'mod') | Out-Null
$fOrig = Join-Path $tmp 'orig\times.rs'
$fMod = Join-Path $tmp 'mod\times.rs'
[System.IO.File]::WriteAllBytes($fOrig, $origBytes)
[System.IO.File]::WriteAllBytes($fMod, [System.Text.Encoding]::UTF8.GetBytes($mod))

function LineSeg([byte[]]$b, [int]$n) {
    $starts = New-Object System.Collections.Generic.List[int]
    $starts.Add(0)
    for ($i = 0; $i -lt $b.Length; $i++) { if ($b[$i] -eq 10) { $starts.Add($i + 1) } }
    if ($n -ge $starts.Count) { return $null }
    $s = $starts[$n - 1]
    $e = if (($n - 1) -lt ($starts.Count - 1)) { $starts[$n] } else { $b.Length }
    $seg = New-Object byte[] ($e - $s)
    [Array]::Copy($b, $s, $seg, 0, $seg.Length)
    return , $seg
}
function ShaOf([byte[]]$b) { return (Get-FileHash -InputStream (New-Object System.IO.MemoryStream(, $b)) -Algorithm SHA256).Hash }

# 1) the narrow red line: the :726 REAL-branch line must survive byte-identically.
#    It moves down (B inserts lines above it), so the check is by CONTENT, not by line number:
#    the byte sequence must occur EXACTLY ONCE in the patched copy.
$mb = [System.IO.File]::ReadAllBytes($fMod)
if (-not (Test-Path $line726Pre)) { Write-Output 'ABORT|times_726_pre.txt missing (run _times726_gate.ps1 -Capture -Phase pre)'; exit 1 }
$pre726 = [System.IO.File]::ReadAllBytes($line726Pre)
$mbLines = New-Object System.Collections.Generic.List[byte[]]
$i = 0; $start = 0
while ($i -lt $mb.Length) {
    if ($mb[$i] -eq 10) {
        $len = $i - $start + 1
        $seg = New-Object byte[] $len
        [Array]::Copy($mb, $start, $seg, 0, $len)
        $mbLines.Add($seg)
        $start = $i + 1
    }
    $i++
}
if ($start -lt $mb.Length) {
    $len = $mb.Length - $start
    $seg = New-Object byte[] $len
    [Array]::Copy($mb, $start, $seg, 0, $len)
    $mbLines.Add($seg)
}
function LineIndexes([System.Collections.Generic.List[byte[]]]$lines, [byte[]]$needle) {
    $hits = New-Object System.Collections.Generic.List[int]
    for ($k = 0; $k -lt $lines.Count; $k++) {
        $l = $lines[$k]
        if ($l.Length -ne $needle.Length) { continue }
        $eq = $true
        for ($j = 0; $j -lt $l.Length; $j++) { if ($l[$j] -ne $needle[$j]) { $eq = $false; break } }
        if ($eq) { $hits.Add($k + 1) }
    }
    return , $hits
}
$hits726 = LineIndexes $mbLines $pre726
$atLine = ($hits726 | ForEach-Object { $_ }) -join ','
Write-Output ("PATCHED_COPY_REAL_LINE_726|BYTES={0}|SHA={1}|OCCURRENCES={2}|AT_NEW_LINE={3}" -f $pre726.Length, (ShaOf $pre726), $hits726.Count, $atLine)
$same726 = ($hits726.Count -eq 1)
if (-not $same726) { Write-Output 'ABORT|REAL_BRANCH_LINE_726_NOT_PRESERVED_EXACTLY_ONCE'; exit 1 }

# 2) the point of B: the old :724 inline four-term line must be GONE (otherwise B is a no-op for P7)
$orig724 = LineSeg $origBytes 724
$hits724 = LineIndexes $mbLines $orig724
Write-Output ("LINE_724_PRE|BYTES={0}|SHA={1}" -f $orig724.Length, (ShaOf $orig724))
Write-Output ("LINE_724_POST_OCCURRENCES={0}" -f $hits724.Count)
$same724 = ($hits724.Count -gt 0)
if ($same724) { Write-Output 'ABORT|LINE_724_UNCHANGED_B_WOULD_BE_A_NOOP_FOR_P7'; exit 1 }

# 3) real unified diff (relative paths only: TEMP has a CJK name)
$ErrorActionPreference = 'Continue'
$diffRaw = & $git -C $tmp diff --no-index --no-color -U3 -- 'orig/times.rs' 'mod/times.rs' 2>$null | Out-String
$ErrorActionPreference = 'Stop'
$diffRaw = $diffRaw.Replace("`r", '')
$diff = $diffRaw -replace '(?m)^diff --git a/orig/times\.rs b/mod/times\.rs$', ('diff --git a/{0} b/{0}' -f $rel)
$diff = $diff -replace '(?m)^--- a/orig/times\.rs$', ('--- a/' + $rel)
$diff = $diff -replace '(?m)^\+\+\+ b/mod/times\.rs$', ('+++ b/' + $rel)
$diff = $diff -replace '(?m)^index .*$', 'index 0000000..2222222 100644'

New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'chk\third_party\runmat\runmat-runtime\src\builtins\math\elementwise') | Out-Null
$chkFile = Join-Path $tmp ('chk\' + ($rel -replace '/', '\'))
[System.IO.File]::WriteAllBytes($chkFile, $origBytes)
$tmpPatch = Join-Path $tmp 'p.diff'
[System.IO.File]::WriteAllText($tmpPatch, $diff, (New-Object System.Text.UTF8Encoding($false)))
$ErrorActionPreference = 'Continue'
& $git -C (Join-Path $tmp 'chk') init -q 2>$null | Out-Null
& $git -C (Join-Path $tmp 'chk') apply --check -- $tmpPatch 2>$null | Out-Null
$applyOk = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = 'Stop'
Write-Output ("GIT_APPLY_CHECK|OK={0}" -f $applyOk)

$hunks = ([regex]::Matches($diff, '(?m)^@@ ')).Count
$added = ([regex]::Matches($diff, '(?m)^\+[^+]')).Count
$removed = ([regex]::Matches($diff, '(?m)^-[^-]')).Count
Write-Output ("HUNKS={0}|ADDED={1}|REMOVED={2}" -f $hunks, $added, $removed)

$header = @(
    '# G6 rule-R patch, VARIANT B  (two change points: scalar :724 + tensor :945-951)'
    '#'
    '# STATUS: **NOT APPLIED** (draft only; the 4-step landing discipline applies when a window opens)'
    '#'
    '# WHY B EXISTS (this is the whole point of B)'
    '#   Variant A (patch/times-946-R.diff) changes only :945-951, i.e. multiply_complex_f64/_f32.'
    '#   P7 (complex(Inf,0)*complex(0,1)) never reaches them: complex() of two f64 scalars is folded'
    '#   back into Value::Complex by complex_tensor_into_value (builtins/common/random_args.rs:250-262,'
    '#   "len()==1 && dtype==F64 -> Value::Complex"), so scalar_times_value (:713) takes the pair,'
    '#   :714-718 does not early-return, :723 sees bi=1.0 and returns the inline four-term product at'
    '#   :724. Hence A is a NO-OP for P7. Full chain with line numbers: G6-PATH-DECISION.md.'
    '#'
    '# WHAT IT CHANGES (three points)'
    '#   - :724  inline four-term product inside scalar_times_value -> gate + rule-R products'
    '#           (THIS is what makes P7 reachable; E2 gate keeps (0,0) operands on the raw formula)'
    '#   - fn multiply_complex_f64 body (old :946) -> same gate + rule-R products'
    '#   - fn multiply_complex_f32 body (old :950) -> same, f32'
    '#   - new fn g6_prod / g6_prod_f32      -> P(x,y): 0 iff one side exact +/-0 and the other +/-Inf'
    '#   No use/import added.'
    '#'
    '# RED LINE (narrowed, per Leader 05:17; the old ":713-727 623 B unchanged" rule is impossible to'
    '# keep if P7 is to be fixed, because :724 lives inside that segment):'
    '#   - :726  Some(Value::Num(ar * br))  MUST stay byte-identical  <- machine-proved below'
    '#   - N5 = (NaN,0)*(0,0) -> (NaN,0) and N8 = (Inf,0)*(Inf,0) -> (Inf,0) unchanged'
    '#   - F3..F8 / F13 unchanged (all of them ride the real branch at :726)'
    ''
    ("# PRE-CHANGE TRIPLES (measured {0})" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    ("#   whole file  : {0} B / sha256 {1}" -f $origBytes.Length, $wholeSha)
    ("#   :726 line   : {0} B / sha256 {1}" -f $pre726.Length, (ShaOf $pre726))
    ("#   patched copy: :726 byte-identical = {0}" -f $same726)
    ("#   patched copy: :724 changed = {0}" -f (-not $same724))
    ("#   git apply --check : {0}" -f $(if ($applyOk) { 'OK (applies cleanly to the current file content)' } else { 'FAILED' }))
    ''
    '# RULE R (evidence-backed revision), for the record:'
    '#   re = P(ar,br) - P(ai,bi) ; im = P(ar,bi) + P(ai,br)'
    '#   P(x,y) = 0 if exactly one side is exact +/-0 and the other is +/-Inf ; else x*y'
    '#   E1 NaN not absorbed; E2 if either operand is exactly (0,0) the gate is closed entirely;'
    '#   E3 real domain not applicable; E4 Inf-Inf inside the subtraction is left alone.'
    ''
) -join "`n"

[System.IO.File]::WriteAllText($patchOut, ($header + "`n" + $diff), (New-Object System.Text.UTF8Encoding($false)))
$pb = [System.IO.File]::ReadAllBytes($patchOut)
$pt = [System.Text.Encoding]::UTF8.GetString($pb)
Write-Output ("PATCH_FILE|BYTES={0}|LF={1}|CR={2}|SHA={3}" -f $pb.Length, ([regex]::Matches($pt, "`n")).Count, ([regex]::Matches($pt, "`r")).Count, (Get-FileHash $patchOut -Algorithm SHA256).Hash)
if (-not $applyOk) { Write-Output 'MAKE_PATCH_B_VERDICT=FAIL'; exit 1 }
Write-Output 'MAKE_PATCH_B_VERDICT=OK'
exit 0
