# ============================================================================
# VERIFY-AFTER ruler for TL-L3-CELL-SPACE-SEP      (ASCII-only on purpose:
# Windows PowerShell 5.1 reads .ps1 as ANSI, non-ASCII literals get mangled.)
#
# THE RULER IS FIXED HERE, BEFORE ANY RUN. Expected exit + expected stdout are
# hard-coded per case. No case is judged after the fact, no tolerance is added
# afterwards.
#
# COMPARISON RULE (declared up front, applied mechanically):
#   1. split stdout on newlines
#   2. trim each line
#   3. collapse runs of spaces/tabs inside a line to ONE space
#   4. drop empty lines
#   PASS = (actual exit == expected exit) AND (normalized actual lines ==
#          expected lines, same count, same order, same text)
#   Anything else = FAIL. The raw stdout/stderr of every case is kept in the
#   TSV so a FAIL can be explained without rerunning.
#
# GROUPS
#   accept  (11 judged + 1 record-only)  cell space-separated literal.
#           Expectations = MATLAB R2026a truth, from
#           matlab_precheck.out.txt (s1..s6,s8) and matlab_addsub.out.txt (t1,t3,t4,t5).
#   hard    (1)  s7_ragged = {1 2; 3}  MUST ERROR (exit != 0).
#           The error TEXT is recorded, NOT matched (leader ruling: error text
#           is not changed by this task).
#   regress (23 judged)  separators that already worked (comma / semicolon /
#           newline / index / comment), from
#           ..\2026-12-08-newline-matrix-evidence\matlab_truth.out.txt
#   r7      (2 RECORD-ONLY)  t8_cell_imag = {1 -2i} and t9_mat_imag = [1 -2i].
#           Leader ruling: record measured values only, DO NOT pre-write an
#           expectation. Both sides are expected to agree (both 1x1); the
#           matrix-side bias predates this task.
#
# INTERPRETATION GUARD
#   A FAIL whose stderr shows a missing builtin / unsupported feature
#   (class, num2str, size on cell, ...) is a NON-PARSER failure. Report it as
#   such; do NOT call it a parser regression and do NOT weaken this ruler.
#
# CASE-COUNT RECONCILIATION  (requested by the leader BEFORE the run)
#   v1 of this ruler promised 13 cells (naming list). v2 splits them across
#   buckets. One line per cell, NOTHING DELETED, NOTHING SILENTLY RE-SCOPED:
#     s1_min_two       -> accept      judged
#     s2_three         -> accept      judged
#     s3_space_rows    -> accept      judged
#     s4_strings       -> accept      judged
#     s5_nested        -> accept      judged
#     s6_mixed_sep     -> accept      judged
#     s7_ragged        -> hard        judged (exit != 0; error text recorded,
#                                     NOT matched)
#     s8_unary_minus   -> accept      judged
#     t1_nospace       -> accept      judged
#     t3_bothspace     -> accept      judged
#     t4_mixed_len     -> accept      judged
#     t5_vars_frontsp  -> accept      judged
#     t8_cell_imag     -> r7          record-only (NO expectation)
#   13 = 11 accept(judged) + 1 hard(judged) + 1 record-only   => 12 judged
#
#   WHY s7_ragged MOVED FROM THE STDOUT BUCKET TO "hard":
#     v1 treated all 13 the same way (run + compare stdout). For s7 that is
#     wrong by construction: the expected behaviour of {1 2; 3} is an ERROR,
#     so there is no stdout line to match. Judging it as an stdout cell would
#     have made it un-passable (MATLAB prints nothing) or would have forced a
#     loosened rule. Same case, same file, only the verdict form changed:
#     "must exit nonzero" instead of "stdout must equal X". No deletion.
#
#   WHY t8_cell_imag HAS NO EXPECTATION:
#     leader ruling - R7 ({1 -2i} juxtaposition) is NOT fixed by this task,
#     therefore writing an expected value would be pre-deciding an unfixed
#     item. It is recorded, not judged.
#
#   WHAT IS NEW BEYOND THE 13:
#     t9_mat_imag      -> r7          record-only (NO expectation)
#     basis: leader ruling that the R7 comparison needs BOTH sides
#     ("{1 -2i}" and "[1 -2i]"), one cell each. It is an addition to the
#     denominator's case list but NOT to the judged denominator.
#
#   DENOMINATORS (must be quoted this way in the report):
#     judged      = 11 accept + 1 hard + 23 regress = 35
#     record_only = 2  (t8_cell_imag, t9_mat_imag)
#     cases run   = 37
#   If a future report shows a different judged denominator, it must explain
#   which cell moved where - that is the whole point of this block.
#
# Usage (only after the leader's GO-RUN):
#   powershell -NoProfile -ExecutionPolicy Bypass -File verify_after.ps1 -Exe "<new-exe>"
# ============================================================================
param(
  [Parameter(Mandatory=$true)][string]$Exe,
  [string]$ExpectSha256 = '',
  [switch]$HeaderOnly
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Exe)) { throw ('exe missing: ' + $Exe) }

# ---- exe fingerprint -> TSV header (leader requirement, 05:36) ---------------
# A results table without the binary triple does not identify WHAT was tested,
# so the triple is written into the TSV header before any case runs.
# -ExpectSha256 is optional: when supplied, a mismatch ABORTS the run (guard
# against testing the wrong binary). Empty default = no assertion.
$exeItem  = Get-Item -LiteralPath $Exe
$exeBytes = $exeItem.Length
$exeMtime = $exeItem.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
$exeSha   = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($ExpectSha256 -ne '' -and $exeSha -ne $ExpectSha256.ToUpper()) {
  throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha)
}
$rulerPath = $MyInvocation.MyCommand.Path
$rulerSha = ''; $rulerBytes = 0
if ($rulerPath -and (Test-Path -LiteralPath $rulerPath)) {
  $rulerSha   = (Get-FileHash -LiteralPath $rulerPath -Algorithm SHA256).Hash
  $rulerBytes = (Get-Item -LiteralPath $rulerPath).Length
}
$here  = $PSScriptRoot
$nlDir = (Resolve-Path (Join-Path $here '..\2026-12-08-newline-matrix-evidence')).Path
$utf8  = New-Object System.Text.UTF8Encoding($false)

# ---- accept: 11 judged (MATLAB R2026a truth) -------------------------------
$accept = @(
  @{ n='s1_min_two';       e=@('size=1 2 numel=2','e1=1 e2=2') },
  @{ n='s2_three';         e=@('size=1 3 numel=3') },
  @{ n='s3_space_rows';    e=@('size=2 2 numel=4') },
  @{ n='s4_strings';       e=@('size=1 2 numel=2','e1=a e2=b') },
  @{ n='s5_nested';        e=@('size=1 2 numel=2','inner_size=1 2') },
  @{ n='s6_mixed_sep';     e=@('size=1 3 numel=3') },
  @{ n='s8_unary_minus';   e=@('size=1 2 numel=2','e1=1 e2=-2') },
  @{ n='t1_nospace';       e=@('size=1 1 numel=1','e1 class=double numel=1 val=-1') },
  @{ n='t3_bothspace';     e=@('size=1 1 numel=1','e1 class=double numel=1 val=-1') },
  @{ n='t4_mixed_len';     e=@('size=1 3 numel=3','e1 class=double numel=1 val=1','e2 class=double numel=1 val=-2','e3 class=double numel=1 val=3') },
  @{ n='t5_vars_frontsp';  e=@('size=1 2 numel=2','e1 class=double numel=1 val=1','e2 class=double numel=1 val=-2') }
)

# ---- hard item: must ERROR (exit != 0); text recorded, not matched ---------
$hard = @( @{ n='s7_ragged' } )

# ---- regress: 23 judged (MATLAB R2026a truth) ------------------------------
$regress = @(
  @{ n='c01_comma_lf';            e=@('2 2') },
  @{ n='c01_comma_crlf';          e=@('2 2') },
  @{ n='c02_space_lf';            e=@('2 2') },
  @{ n='c02_space_crlf';          e=@('2 2') },
  @{ n='c03_str_lf';              e=@('2 2') },
  @{ n='c03_str_crlf';            e=@('2 2') },
  @{ n='c04_singleline_space_lf'; e=@('1 2') },
  @{ n='c05_singleline_semi_lf';  e=@('2 2') },
  @{ n='c06_singleline_comma_lf'; e=@('1 2') },
  @{ n='m01_nl_lf';               e=@('2 2') },
  @{ n='m01_nl_crlf';             e=@('2 2') },
  @{ n='m02_semi_lf';             e=@('2 2') },
  @{ n='m02_semi_crlf';           e=@('2 2') },
  @{ n='m03_mix_lf';              e=@('3 2') },
  @{ n='m04_blank_lf';            e=@('2 2') },
  @{ n='m05_multispace_lf';       e=@('2 2') },
  @{ n='m06_tab_lf';              e=@('2 2') },
  @{ n='k01_cont_matrix_lf';      e=@('1 4') },
  @{ n='k02_cont_expr_lf';        e=@('3') },
  @{ n='n01_comment_then_nl_lf';  e=@('3') },
  @{ n='n02_comment_in_matrix_lf';e=@('2 2') },
  @{ n='i01_index_lf';            e=@('3') },
  @{ n='i01_index_crlf';          e=@('3') }
)

# ---- R7 pair: RECORD ONLY, no expectation ----------------------------------
$r7 = @( @{ n='t8_cell_imag' }, @{ n='t9_mat_imag' } )

function Normalize([string]$s) {
  if ($null -eq $s) { return @() }
  $acc = New-Object System.Collections.Generic.List[string]
  foreach ($l in ($s -split "`r?`n")) {
    $t = $l.Trim()
    $t = [regex]::Replace($t, '[ \t]+', ' ')
    if ($t -ne '') { $acc.Add($t) }
  }
  return $acc.ToArray()
}

function Invoke-Case([string]$dir, [string]$name) {
  $file = Join-Path $dir ($name + '.m')
  $r = @{ code='NOTEST'; so=''; se=''; soRaw=''; missing=$false }
  if (-not (Test-Path -LiteralPath $file)) { $r.missing = $true; return $r }
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $Exe
  $psi.Arguments = 'run "' + $file + '"'
  $psi.WorkingDirectory = $dir
  $psi.UseShellExecute = $false
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.CreateNoWindow = $true
  $pr = New-Object System.Diagnostics.Process
  $pr.StartInfo = $psi
  $null = $pr.Start()
  $so = $pr.StandardOutput.ReadToEnd()
  $se = $pr.StandardError.ReadToEnd()
  $ok = $pr.WaitForExit(60000)
  if (-not $ok) { try { $pr.Kill() } catch {} }
  $pr.Refresh()
  if ($ok) { $r.code = [string]$pr.ExitCode } else { $r.code = 'TIMEOUT' }
  $r.soRaw = $so
  $r.se = $se
  $r.so = (Normalize $so)
  $pr.Dispose()
  return $r
}

$rows = New-Object System.Collections.Generic.List[string]
# --- header: WHAT was tested goes first, before any result row --------------
$rows.Add("#meta`tkey`tvalue")
$rows.Add("#meta`texe_path`t"     + $Exe)
$rows.Add("#meta`texe_bytes`t"    + $exeBytes)
$rows.Add("#meta`texe_mtime`t"    + $exeMtime)
$rows.Add("#meta`texe_sha256`t"   + $exeSha)
$rows.Add("#meta`truler_path`t"   + $rulerPath)
$rows.Add("#meta`truler_bytes`t"  + $rulerBytes)
$rows.Add("#meta`truler_sha256`t" + $rulerSha)
$rows.Add("#meta`tdenominators`tjudged=35 (accept 11 + hard 1 + regress 23); record_only=2; cases_run=37")
$rows.Add("#meta`trun_started`t"  + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add("group`tcase`texit`texpected_exit`tverdict`tstdout_norm`tstderr_first")

# -HeaderOnly: prove the header path works WITHOUT running any case.
# Writes to a separate probe file so a later real run cannot be confused with it.
if ($HeaderOnly) {
  $probe = Join-Path $here 'verify_after_header_probe.tsv'
  [System.IO.File]::WriteAllLines($probe, $rows, $utf8)
  'HEADER-ONLY: no case was run.'
  Get-Content -LiteralPath $probe
  exit 0
}

$nPass = 0; $nFail = 0; $nRecord = 0
# per-bucket counters: the report MUST give 11/11, 1/1, 23/23 separately,
# never one merged 35/35 (leader ruling).
$gAcc  = @{ p=0; t=0; name='accept' }
$gHard = @{ p=0; t=0; name='hard' }
$gReg  = @{ p=0; t=0; name='regress' }

# judged helper
function Judge([string]$group, [string]$dir, [hashtable]$c) {
  $r = Invoke-Case $dir $c.n
  $exp = $c.e
  $act = @($r.so)
  $verdict = 'FAIL'
  if ($r.missing) {
    $verdict = 'FAIL-NOFILE'
  } elseif ($r.code -eq '0' -and $act.Count -eq $exp.Count) {
    $same = $true
    for ($i = 0; $i -lt $exp.Count; $i++) { if ($act[$i] -ne $exp[$i]) { $same = $false; break } }
    if ($same) { $verdict = 'PASS' } else { $verdict = 'FAIL-STDOUT' }
  } elseif ($r.code -ne '0') {
    $verdict = 'FAIL-EXIT'
  } else {
    $verdict = 'FAIL-LINECOUNT'
  }
  $seFirst = ''
  if ($r.se -ne '') { $seFirst = (($r.se -split "`r?`n")[0]).Trim() }
  $soOne = ($act -join ' | ')
  if ($soOne.Length -gt 300) { $soOne = $soOne.Substring(0,300) + '...' }
  $rows.Add(($group + "`t" + $c.n + "`t" + $r.code + "`t0`t" + $verdict + "`t" + $soOne + "`t" + $seFirst))
  if ($group -eq 'accept') { $gAcc.t++; if ($verdict -eq 'PASS') { $gAcc.p++ } }
  if ($group -eq 'regress') { $gReg.t++; if ($verdict -eq 'PASS') { $gReg.p++ } }
  if ($verdict -eq 'PASS') { $script:nPass++ } else { $script:nFail++ }
}

foreach ($c in $accept)  { Judge 'accept'  $here  $c }
foreach ($c in $regress) { Judge 'regress' $nlDir $c }

# hard item: MUST error
foreach ($c in $hard) {
  $r = Invoke-Case $here $c.n
  $seFirst = ''
  if ($r.se -ne '') { $seFirst = (($r.se -split "`r?`n")[0]).Trim() }
  $verdict = 'FAIL-NOERROR'
  if ($r.missing) { $verdict = 'FAIL-NOFILE' }
  elseif ($r.code -ne '0' -and $r.code -ne 'TIMEOUT') { $verdict = 'PASS-ERRORS-AS-EXPECTED' }
  $rows.Add(('hard' + "`t" + $c.n + "`t" + $r.code + "`tnonzero`t" + $verdict + "`t" + ($r.so -join ' | ') + "`t" + $seFirst))
  $gHard.t++
  if ($verdict -eq 'PASS-ERRORS-AS-EXPECTED') { $gHard.p++ }
  if ($verdict -eq 'PASS-ERRORS-AS-EXPECTED') { $script:nPass++ } else { $script:nFail++ }
}

# R7 pair: record only
foreach ($c in $r7) {
  $r = Invoke-Case $here $c.n
  $seFirst = ''
  if ($r.se -ne '') { $seFirst = (($r.se -split "`r?`n")[0]).Trim() }
  $rows.Add(('r7-record-only' + "`t" + $c.n + "`t" + $r.code + "`t(no-expectation)`tRECORD-ONLY`t" + ($r.so -join ' | ') + "`t" + $seFirst))
  $script:nRecord++
}

$out = Join-Path $here 'verify_after_results.tsv'
[System.IO.File]::WriteAllLines($out, $rows, $utf8)

$summary = @(
  ('exe_path='      + $Exe),
  ('exe_bytes='     + $exeBytes),
  ('exe_mtime='     + $exeMtime),
  ('exe_sha256='    + $exeSha),
  ('ruler_bytes='   + $rulerBytes),
  ('ruler_sha256='  + $rulerSha),
  ('accept='        + $gAcc.p  + '/' + $gAcc.t  + '   (expected 11/11)'),
  ('hard='          + $gHard.p + '/' + $gHard.t + '   (expected 1/1, s7_ragged must exit != 0)'),
  ('regress='       + $gReg.p  + '/' + $gReg.t  + '   (expected 23/23)'),
  ('judged_total='  + $nPass   + '/' + ($nPass + $nFail) + '   (expected denominator 35)'),
  ('record_only='   + $nRecord + '   (t8_cell_imag, t9_mat_imag; no expectation)'),
  ('cases_run='     + ($nPass + $nFail + $nRecord)),
  ('tsv='           + $out)
)
$summary | ForEach-Object { $_ }
if ($nFail -gt 0) { exit 1 } else { exit 0 }
