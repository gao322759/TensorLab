# ASCII-only. Builds the G6 rule-R patch for times.rs:945-951 as a REAL unified diff (git-generated,
# so hunk counts are machine-derived, not hand-counted), proves it applies cleanly, and proves by
# BYTES that it does not touch :713-727. Writes only into the unit dir + %TEMP%. NOT APPLIED.
$ErrorActionPreference = 'Stop'
$unit = $PSScriptRoot
$repo = Split-Path (Split-Path (Split-Path $unit -Parent) -Parent) -Parent
$git = 'C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe'
$rel = 'third_party/runmat/runmat-runtime/src/builtins/math/elementwise/times.rs'
$src = Join-Path $repo ($rel -replace '/', '\')
$segPre = Join-Path $unit 'times_713_727_pre.txt'
$patchOut = Join-Path $unit 'patch\times-946-R.diff'
New-Item -ItemType Directory -Force -Path (Split-Path $patchOut -Parent) | Out-Null

$origBytes = [System.IO.File]::ReadAllBytes($src)
$text = [System.Text.Encoding]::UTF8.GetString($origBytes)
$wholeSha = (Get-FileHash $src -Algorithm SHA256).Hash
Write-Output ("SOURCE|BYTES={0}|SHA={1}" -f $origBytes.Length, $wholeSha)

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
    '// G6 rule R (evidence-backed revision, see G6-UNIFIED-RULE-DESIGN.md)'
    '// P(x,y) = 0 iff exactly one side is an exact zero and the other side is +/-Inf'
    '// NaN is NOT absorbed (0*NaN stays NaN); the guard above closes the gate when either operand'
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

function ShaOfText([string]$s) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($s)
    return (Get-FileHash -InputStream (New-Object System.IO.MemoryStream(, $bytes)) -Algorithm SHA256).Hash
}
Write-Output ("ANCHOR_F64|BYTES={0}|SHA={1}" -f ([System.Text.Encoding]::UTF8.GetByteCount($oldF64) + 1), (ShaOfText ($oldF64 + "`n")))
Write-Output ("ANCHOR_F32|BYTES={0}|SHA={1}" -f ([System.Text.Encoding]::UTF8.GetByteCount($oldF32) + 1), (ShaOfText ($oldF32 + "`n")))

if (-not $text.Contains($oldF64)) { Write-Output 'ABORT|F64_ANCHOR_NOT_FOUND'; exit 1 }
if (-not $text.Contains($oldF32)) { Write-Output 'ABORT|F32_ANCHOR_NOT_FOUND'; exit 1 }
# f32 block appears once; replace it first so the f64 replacement cannot shadow it
$mod = $text.Replace($oldF32, $newF32)
$mod = $mod.Replace($oldF64, $newF64)
if ($mod -eq $text) { Write-Output 'ABORT|NO_CHANGE'; exit 1 }

$tmp = Join-Path $env:TEMP ('g6patch_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'orig') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'mod') | Out-Null
$fOrig = Join-Path $tmp 'orig\times.rs'
$fMod = Join-Path $tmp 'mod\times.rs'
[System.IO.File]::WriteAllBytes($fOrig, $origBytes)
[System.IO.File]::WriteAllBytes($fMod, [System.Text.Encoding]::UTF8.GetBytes($mod))

# 1) prove the patch does not touch :713-727, by bytes, on the modified copy
$mb = [System.IO.File]::ReadAllBytes($fMod)
$starts = New-Object System.Collections.Generic.List[int]
$starts.Add(0)
for ($i = 0; $i -lt $mb.Length; $i++) { if ($mb[$i] -eq 10) { $starts.Add($i + 1) } }
$s = $starts[712]; $e = $starts[727]
$mseg = New-Object byte[] ($e - $s)
[Array]::Copy($mb, $s, $mseg, 0, $mseg.Length)
$preBytes = [System.IO.File]::ReadAllBytes($segPre)
$segSame = ($mseg.Length -eq $preBytes.Length)
if ($segSame) { for ($k = 0; $k -lt $mseg.Length; $k++) { if ($mseg[$k] -ne $preBytes[$k]) { $segSame = $false; break } } }
$mSegSha = (Get-FileHash -InputStream (New-Object System.IO.MemoryStream(, $mseg)) -Algorithm SHA256).Hash
Write-Output ("PATCHED_COPY_SEG_713_727|BYTES={0}|SHA={1}|IDENTICAL_TO_PRE={2}" -f $mseg.Length, $mSegSha, $segSame)
if (-not $segSame) { Write-Output 'ABORT|PATCH_WOULD_TOUCH_RED_LINE'; exit 1 }

# 2) real unified diff, hunk counts machine-derived (relative paths only: the TEMP dir has a CJK name,
#    git would C-escape absolute paths in the header and the rewrite below could not match them)
$ErrorActionPreference = 'Continue'
$diffRaw = & $git -C $tmp diff --no-index --no-color -U3 -- 'orig/times.rs' 'mod/times.rs' 2>$null | Out-String
$ErrorActionPreference = 'Stop'
$diffRaw = $diffRaw.Replace("`r", '')
$diff = $diffRaw -replace '(?m)^diff --git a/orig/times\.rs b/mod/times\.rs$', ('diff --git a/{0} b/{0}' -f $rel)
$diff = $diff -replace '(?m)^--- a/orig/times\.rs$', ('--- a/' + $rel)
$diff = $diff -replace '(?m)^\+\+\+ b/mod/times\.rs$', ('+++ b/' + $rel)
$diff = $diff -replace '(?m)^index .*$', 'index 0000000..1111111 100644'
New-Item -ItemType Directory -Force -Path (Join-Path $tmp 'chk\third_party\runmat\runmat-runtime\src\builtins\math\elementwise') | Out-Null
$chkFile = Join-Path $tmp ('chk\' + ($rel -replace '/', '\'))
[System.IO.File]::WriteAllBytes($chkFile, $origBytes)
$tmpPatch = Join-Path $tmp 'p.diff'
[System.IO.File]::WriteAllText($tmpPatch, $diff, (New-Object System.Text.UTF8Encoding($false)))
& $git -C (Join-Path $tmp 'chk') init -q 2>$null | Out-Null
$ErrorActionPreference = 'Continue'
& $git -C (Join-Path $tmp 'chk') apply --check -- $tmpPatch 2>$null | Out-Null
$applyOk = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = 'Stop'
Write-Output ("GIT_APPLY_CHECK|OK={0}" -f $applyOk)
if (-not $applyOk) { Write-Output 'GIT_APPLY_CHECK_DETAIL|see _make_patch.out.txt, re-run with verbose manually' }

$header = @(
    '# G6 rule-R patch for third_party/runmat/runmat-runtime/src/builtins/math/elementwise/times.rs'
    '#'
    '# STATUS: **NOT APPLIED** (draft only; must go through the 4-step landing discipline when the window opens)'
    '#'
    '# WHAT IT CHANGES (exactly two function bodies + two new helpers):'
    '#   - fn multiply_complex_f64  (body at the old :946)  -> gate + rule-R products'
    '#   - fn multiply_complex_f32  (body at the old :950)  -> same rule, f32'
    '#   - new fn g6_prod / g6_prod_f32                     -> P(x,y): 0 iff exact-zero vs +/-Inf'
    '#   Nothing else in the file is touched; no use/import is added.'
    '#'
    '# WHY :713-727 IS NOT TOUCHED'
    '#   scalar_times_value (:713-727) intercepts every 1x1 non-tensor operand pair. If BOTH imaginary'
    '#   parts are exactly +/-0 it returns a pure real product (:723/:726) and never reaches the complex'
    '#   formula; cells N5 (NaN,0)*(0,0) -> (NaN,0) and N8 (Inf,0)*(Inf,0) -> (Inf,0) live on that real'
    '#   path and ALREADY match MATLAB. Changing it would regress them. Measured: 7 fold-probe cells'
    '#   (F3..F8, F13) take the real path and TL == ML on all of them.'
    '#   Machine proof attached below: the patched copy keeps :713-727 byte-identical.'
    '#'
    '# WHY :724 (the inline four-term formula inside scalar_times_value) IS ALSO NOT TOUCHED'
    '#   :724 only runs when at least one imaginary part is non-zero AND neither operand is a'
    '#   Tensor/ComplexTensor (else :714-718 already returned None). The R gate is provably inert'
    '#   on that branch: E3 (real domain) plus the fact that a cell with both imaginary parts exactly'
    '#   0 never reaches :724 at all. Touching :724 would widen the blast radius with no predicted gain.'
    '#'
    '# ANCHOR (verbatim, unchanged by this patch) - fn multiply_complex_f64, 143 B incl trailing LF'
    '#   fn multiply_complex_f64(lhs: (f64, f64), rhs: (f64, f64)) -> (f64, f64) {'
    '#       (lhs.0 * rhs.0 - lhs.1 * rhs.1, lhs.0 * rhs.1 + lhs.1 * rhs.0)'
    '#   }'
    '# ANCHOR (verbatim, unchanged by this patch) - fn multiply_complex_f32, 143 B incl trailing LF'
    '#   fn multiply_complex_f32(lhs: (f32, f32), rhs: (f32, f32)) -> (f32, f32) {'
    '#       (lhs.0 * rhs.0 - lhs.1 * rhs.1, lhs.0 * rhs.1 + lhs.1 * rhs.0)'
    '#   }'
    '#   ANCHOR shas: f64 = C17F415BDC0B8098905FA16180C6C84B1414A008B71DE6C5904EEB1E7F6F03FA'
    '#                f32 = 78A4D8825A0FA07345B3C06B1C2A9E5A3A12E205F1A05E21BF22A0D8C3FAD2D6'
    '#'
    '# LINES CHANGED (old file numbering): :945-951 only (two fn bodies), plus 20 appended lines'
    '#   for g6_prod / g6_prod_f32 immediately after :951. Everything from :952 on shifts down by 20'
    '#   lines; nothing before :945 moves.'
    '#'
    ("# PRE-CHANGE TRIPLES (measured {0})" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    ("#   whole file  : {0} B / sha256 {1}" -f $origBytes.Length, $wholeSha)
    ("#   :713-727 seg: {0} B / sha256 {1}" -f $preBytes.Length, (Get-FileHash $segPre -Algorithm SHA256).Hash)
    '#   patched-copy :713-727 stays byte-identical (see PATCHED_COPY_SEG line in _make_patch.out.txt)'
    ("#   git apply --check : {0}" -f $(if ($applyOk) { 'OK (applies cleanly to the current file content)' } else { 'FAILED - see _make_patch.out.txt' }))
    '#'
    '# RULE R (evidence-backed revision), for the record:'
    '#   re = P(ar,br) - P(ai,bi) ; im = P(ar,bi) + P(ai,br)'
    '#   P(x,y) = 0 if exactly one side is exact +/-0 and the other is +/-Inf ; else x*y'
    '#   E1 NaN not absorbed; E2 if either operand is exactly (0,0) the gate is closed entirely;'
    '#   E4 Inf-Inf inside the subtraction is left alone (another mechanism, not this task).'
    ''
) -join "`n"

[System.IO.File]::WriteAllText($patchOut, ($header + "`n" + $diff), (New-Object System.Text.UTF8Encoding($false)))
$pb = [System.IO.File]::ReadAllBytes($patchOut)
$pt = [System.Text.Encoding]::UTF8.GetString($pb)
Write-Output ("PATCH_FILE|BYTES={0}|LF={1}|CR={2}|SHA={3}" -f $pb.Length, ([regex]::Matches($pt, "`n")).Count, ([regex]::Matches($pt, "`r")).Count, (Get-FileHash $patchOut -Algorithm SHA256).Hash)
Write-Output ("HUNKS={0}|ADDED={1}|REMOVED={2}" -f ([regex]::Matches($diff, '(?m)^@@ ')).Count, ([regex]::Matches($diff, '(?m)^\+[^+]')).Count, ([regex]::Matches($diff, '(?m)^-[^-]')).Count)
if (-not $applyOk) { exit 1 }
Write-Output 'MAKE_PATCH_VERDICT=OK'
exit 0
