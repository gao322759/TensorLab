# check_case_count.ps1 -- executable guard against the "toolbox_compare silent 0 cases" false-green channel.
#
# WHY THIS EXISTS (pit 65):
#   tests\toolbox_compare.mjs prints a summary line that looks identical whether it ran
#   a full category or nothing at all:  "0 passed, 0 failed, ... 0 skipped".
#   Line 969 of that script: process.exit(counts.FAIL > 0 || counts.CRASH > 0 ? 1 : 0)
#   => an empty case set exits 0. "Ran nothing" and "ran everything, all green" are
#   indistinguishable to anyone reading only the exit code or the FAIL count.
#
# WHAT IT CHECKS (each item prints PASS/FAIL; any FAIL => exit 1)
#   SUMMARY_PRESENT     : the 8-bucket summary line exists at all
#   SUMMARY_NONZERO     : passed+failed+timeout+crash+warn+known+known-case+skipped > 0
#                         (all-zero => nothing was judged => NOT a pass)
#   PASSED_POSITIVE     : passed > 0
#   DECLARED_CASES      : the "> <label> (<N> cases)" declaration line exists and N > 0
#                         (skipped, and reported as SKIPPED, when -NoMatlab is given)
#   BATCH_TOTAL_EQ_DECL : sum of "batch i/M (<k> cases)" equals the declared N
#   PASSED_LE_DECLARED  : passed <= declared N (a run cannot pass more cases than it declared;
#                         this is the one internal-consistency check that needs no caller input,
#                         and it catches a doctored/incoherent log)
#   EXPECTED_PASSED     : passed == -ExpectedPassed      (only when -ExpectedPassed >= 0)
#   EXPECTED_CASES      : declared N == -ExpectedCases   (only when -ExpectedCases >= 0)
#
# DELIBERATE NON-CHECK: passed == declared N is NOT enforced in general.
#   Cases with matlab:false are counted as skipped, so a legitimate run may have
#   passed < declared (e.g. graphics cases on a host without a MATLAB graphics stack).
#   Enforcing equality would create false FAILs. Callers that DO want an exact count
#   must pass -ExpectedPassed / -ExpectedCases explicitly.
#
# USAGE
#   powershell -NoProfile -ExecutionPolicy Bypass -File check_case_count.ps1 `
#       -Log <captured stdout of toolbox_compare.mjs> -ExpectedPassed 200 -ExpectedCases 200
#
# Exit codes: 0 = all checks PASS ; 1 = at least one FAIL.

param(
    [Parameter(Mandatory = $true)][string]$Log,
    [int]$ExpectedPassed = -1,
    [int]$ExpectedCases = -1,
    [switch]$NoMatlab
)

$ErrorActionPreference = 'Stop'
$fail = 0

function Emit([string]$item, [string]$verdict, [string]$observed, [string]$expected) {
    ('CASECOUNT {0}={1} | observed={2} | expected={3}' -f $item, $verdict, $observed, $expected)
    if ($verdict -eq 'FAIL') { $script:fail = $script:fail + 1 }
}

if (-not (Test-Path -LiteralPath $Log)) {
    Emit 'LOG_EXISTS' 'FAIL' 'file missing' $Log
    Emit '' 'FAIL' '' ''
    ('CASECOUNT_VERDICT=FAIL (log not found)')
    exit 1
}
Emit 'LOG_EXISTS' 'PASS' $Log 'file present'

$text = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $Log).Path)

# --- summary line -----------------------------------------------------------
$sumRe = '(?m)^(\d+) passed, (\d+) failed, (\d+) timeout, (\d+) crash, (\d+) warn, (\d+) known, (\d+) known-case, (\d+) skipped'
$sum = [regex]::Match($text, $sumRe)
if (-not $sum.Success) {
    Emit 'SUMMARY_PRESENT' 'FAIL' 'no 8-bucket summary line' 'one summary line'
    $passed = -1; $total = -1
}
else {
    Emit 'SUMMARY_PRESENT' 'PASS' $sum.Value 'one summary line'
    $passed = [int]$sum.Groups[1].Value
    $total = 0
    for ($g = 1; $g -le 8; $g++) { $total = $total + [int]$sum.Groups[$g].Value }
    $v = if ($total -gt 0) { 'PASS' } else { 'FAIL' }
    Emit 'SUMMARY_NONZERO' $v ("buckets_sum=" + $total) '> 0 (all-zero means nothing was judged)'
    $v2 = if ($passed -gt 0) { 'PASS' } else { 'FAIL' }
    Emit 'PASSED_POSITIVE' $v2 ("passed=" + $passed) '> 0'
}

# --- declared case count ----------------------------------------------------
$declRe = '(?m)^>\s.*\((\d+) cases\)\s*$'
$declMatches = [regex]::Matches($text, $declRe)
$declared = -1
if ($NoMatlab) {
    Emit 'DECLARED_CASES' 'SKIPPED' 'n/a (-NoMatlab)' 'n/a'
}
elseif ($declMatches.Count -eq 0) {
    Emit 'DECLARED_CASES' 'FAIL' 'no "> <label> (<N> cases)" line' 'one declaration line'
}
else {
    $declared = [int]$declMatches[$declMatches.Count - 1].Groups[1].Value
    $v = if ($declared -gt 0) { 'PASS' } else { 'FAIL' }
    Emit 'DECLARED_CASES' $v ("declared=" + $declared) '> 0'
}

# --- batch chunk accounting -------------------------------------------------
$batchRe = '(?m)^\s*batch (\d+)/(\d+) \((\d+) cases\)'
$batchMatches = [regex]::Matches($text, $batchRe)
if ($batchMatches.Count -eq 0) {
    if ($NoMatlab) { Emit 'BATCH_TOTAL_EQ_DECL' 'SKIPPED' 'n/a (-NoMatlab)' 'n/a' }
    else { Emit 'BATCH_TOTAL_EQ_DECL' 'FAIL' 'no batch line' ('sum of chunks == ' + $declared) }
}
else {
    $bt = 0
    foreach ($m in $batchMatches) { $bt = $bt + [int]$m.Groups[3].Value }
    $v = if ($declared -ge 0 -and $bt -eq $declared) { 'PASS' } else { 'FAIL' }
    Emit 'BATCH_TOTAL_EQ_DECL' $v ("batch_sum=" + $bt + " chunks=" + $batchMatches.Count) ("== declared " + $declared)
}

# --- explicit expectations --------------------------------------------------
if ($declared -ge 0 -and $passed -ge 0) {
    $v = if ($passed -le $declared) { 'PASS' } else { 'FAIL' }
    Emit 'PASSED_LE_DECLARED' $v ("passed=" + $passed + " declared=" + $declared) 'passed <= declared'
}
else {
    Emit 'PASSED_LE_DECLARED' 'SKIPPED' 'declared or passed unavailable' 'n/a'
}
if ($ExpectedPassed -ge 0) {
    $v = if ($passed -eq $ExpectedPassed) { 'PASS' } else { 'FAIL' }
    Emit 'EXPECTED_PASSED' $v ("passed=" + $passed) ("== " + $ExpectedPassed)
}
else {
    Emit 'EXPECTED_PASSED' 'SKIPPED' 'not supplied' 'n/a'
}
if ($ExpectedCases -ge 0) {
    $v = if ($declared -eq $ExpectedCases) { 'PASS' } else { 'FAIL' }
    Emit 'EXPECTED_CASES' $v ("declared=" + $declared) ("== " + $ExpectedCases)
}
else {
    Emit 'EXPECTED_CASES' 'SKIPPED' 'not supplied' 'n/a'
}

# --- verdict ----------------------------------------------------------------
if ($fail -gt 0) {
    ('CASECOUNT_VERDICT=FAIL (' + $fail + ' item(s) failed)')
    exit 1
}
('CASECOUNT_VERDICT=PASS')
exit 0
