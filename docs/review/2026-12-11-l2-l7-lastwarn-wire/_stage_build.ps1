# ASCII-only. Build the staged (rename-ready) copies of the three files OUTSIDE third_party.
# Applies the two warning.rs edits and the one mod.rs edit to fresh copies of the current
# (reverted) files, so the staged content is byte-derived from the in-tree baseline.
$unit = $PSScriptRoot
$p1 = Split-Path $unit -Parent
$p2 = Split-Path $p1 -Parent
$repo = Split-Path $p2 -Parent
$src = Join-Path $repo 'third_party\runmat\runmat-runtime\src\builtins\diagnostics'
$stage = Join-Path $unit 'patch\stage'
New-Item -ItemType Directory -Force -Path $stage | Out-Null

function Load([string]$p) { return [System.IO.File]::ReadAllText($p) }
function Save([string]$p, [string]$t) { [System.IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($false))) }

# --- warning.rs ---
$w = Load (Join-Path $src 'warning.rs')
$wOrig = $w

$r1old = "        if matches!(action, WarningAction::Display | WarningAction::AsError) {`n            mgr.record_last(&identifier, &message);`n        }"
$r1new = "        // lastwarn record condition, measured on R2026a in`n        // docs/review/2026-12-11-l2-l7-lastwarn-wire: suppressed warnings ARE recorded,`n        // warnings promoted to errors are NOT.`n        if matches!(action, WarningAction::Display | WarningAction::Suppress) {`n            mgr.record_last(&identifier, &message);`n        }"
if (-not $w.Contains($r1old)) { 'STAGE_ERR=R1_not_found'; exit 2 }
$w = $w.Replace($r1old, $r1new)

$r2old = "fn with_manager<F, R>(func: F) -> R`nwhere`n    F: FnOnce(&mut WarningManager) -> R,`n{`n    let mut guard = manager().lock().expect(`"warning manager mutex poisoned`");`n    func(&mut guard)`n}"
$r2new = $r2old + "`n`n/// Snapshot of the recorded last warning `(identifier, message)`.`n///`n/// Used by the `lastwarn` builtin; kept `pub(crate)` so WarningManager stays private.`npub(crate) fn last_warning_snapshot() -> Option<(String, String)> {`n    with_manager(|mgr| mgr.last_warning.clone())`n}`n`n/// Replace the recorded last warning, returning the previous value.`n///`n/// Passing None clears the record (same effect on this field as reset).`npub(crate) fn replace_last_warning(next: Option<(String, String)>) -> Option<(String, String)> {`n    with_manager(|mgr| std::mem::replace(&mut mgr.last_warning, next))`n}"
if (-not $w.Contains($r2old)) { 'STAGE_ERR=R2_not_found'; exit 2 }
$w = $w.Replace($r2old, $r2new)
Save (Join-Path $stage 'warning.rs') $w

# --- mod.rs ---
$m = Load (Join-Path $src 'mod.rs')
$mold = "pub mod error;`npub mod rethrow;"
$mnew = "pub mod error;`npub mod lastwarn;`npub mod rethrow;"
if (-not $m.Contains($mold)) { 'STAGE_ERR=R3_not_found'; exit 2 }
$m = $m.Replace($mold, $mnew)
Save (Join-Path $stage 'mod.rs') $m

# --- lastwarn.rs: reuse the already-staged new file, with the build_runtime_error arg made
#     type-agnostic (pass String instead of impl Into<String>) to survive any builder bound.
$lw = Load (Join-Path $unit 'patch\lastwarn.rs.new')
$lwOld = "    let mut builder = build_runtime_error(message).with_builtin(BUILTIN_NAME);"
$lwNew = "    let mut builder = build_runtime_error(message.into()).with_builtin(BUILTIN_NAME);"
if ($lw.Contains($lwOld)) { $lw = $lw.Replace($lwOld, $lwNew); 'LASTMKN=patched' } else { 'LASTMKN=already_or_absent' }
Save (Join-Path $stage 'lastwarn.rs') $lw

foreach ($f in @('warning.rs', 'mod.rs', 'lastwarn.rs')) {
    $p = Join-Path $stage $f
    $b = [System.IO.File]::ReadAllBytes($p)
    $lf = 0; $cr = 0
    foreach ($x in $b) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
    '{0}|{1}|LF{2}|CR{3}|{4}' -f $f, $b.Length, $lf, $cr, (Get-FileHash $p -Algorithm SHA256).Hash
}

# --- marker self-check on staged content (pre-flight, not a compile) ---
$ws = Load (Join-Path $stage 'warning.rs')
'MARK_GUARD=' + $ws.Contains('WarningAction::Display | WarningAction::Suppress')
'MARK_ASERROR_GONE=' + (-not $ws.Contains('WarningAction::Display | WarningAction::AsError'))
'MARK_SNAPSHOT_FN=' + $ws.Contains('pub(crate) fn last_warning_snapshot()')
'MARK_REPLACE_FN=' + $ws.Contains('pub(crate) fn replace_last_warning(')
'MARK_PUSH_COUNT2=' + ((([regex]::Matches($ws, 'warning_store::push')).Count) -eq 2)
$ms = Load (Join-Path $stage 'mod.rs')
'MARK_MOD_LASTWARN=' + $ms.Contains('pub mod lastwarn;')
$ls = Load (Join-Path $stage 'lastwarn.rs')
'MARK_LW_NAME=' + $ls.Contains('name = "lastwarn"')
'MARK_LW_DESCRIPTOR=' + $ls.Contains('LASTWARN_DESCRIPTOR')
'MARK_LW_OUTPUTLIST=' + $ls.Contains('Value::OutputList')
'MARK_LW_OUTCOUNT=' + $ls.Contains('current_output_count()')
'MARK_LW_STRING_ARG=' + $ls.Contains('build_runtime_error(message.into())')
