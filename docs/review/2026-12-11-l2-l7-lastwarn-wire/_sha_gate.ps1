# ASCII-only. SHA gate for the lastwarn landing (Leader 03:42: sha > status set-diff).
#   -Mode before  -> writes sha-manifest-before.txt (40 pre-existing dirty files + the 3 targets)
#   -Mode after   -> recomputes and judges:
#        EXPECTED: warning.rs / mod.rs sha MUST change to the staged values; lastwarn.rs MUST appear.
#        FORBIDDEN: every one of the 40 pre-existing paths keeps the exact same sha.
#        FORBIDDEN: any brand-new untracked entry under third_party/runmat.
param(
    [ValidateSet('before', 'after')][string]$Mode = 'before',
    [string]$StatusFile = 'status-before-20261211-0341.txt',
    [string]$Manifest = 'sha-manifest-before.txt'
)
$unit = $PSScriptRoot
$repo = Split-Path (Split-Path (Split-Path $unit -Parent) -Parent) -Parent
$git = 'C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe'
$diag = 'third_party/runmat/runmat-runtime/src/builtins/diagnostics'
$targets = @(
    ('{0}/warning.rs' -f $diag),
    ('{0}/mod.rs' -f $diag),
    ('{0}/lastwarn.rs' -f $diag)
)

function OneLine([System.IO.FileInfo]$fi) {
    $rel = $fi.FullName.Substring($repo.Length + 1).Replace('\', '/')
    $b = [System.IO.File]::ReadAllBytes($fi.FullName)
    $sha = (Get-FileHash -LiteralPath $fi.FullName -Algorithm SHA256).Hash
    return ('{0}|{1}|{2}' -f $rel, $b.Length, $sha)
}
function ExpandRel([string]$rel) {
    $abs = Join-Path $repo ($rel.Replace('/', '\'))
    if (Test-Path -LiteralPath $abs -PathType Container) {
        Get-ChildItem -LiteralPath $abs -Recurse -File | ForEach-Object { OneLine $_ }
    } elseif (Test-Path -LiteralPath $abs) {
        OneLine (Get-Item -LiteralPath $abs)
    } else {
        ('{0}|0|ABSENT' -f $rel)
    }
}

$relSet = New-Object System.Collections.Generic.List[string]
foreach ($t in $targets) { $relSet.Add($t) }
$statusPath = Join-Path $unit $StatusFile
if (Test-Path -LiteralPath $statusPath) {
    foreach ($l in [System.IO.File]::ReadAllLines($statusPath)) {
        if ($l.Length -lt 4) { continue }
        $rel = $l.Substring(3).Trim().Replace('\', '/')
        if (-not $relSet.Contains($rel)) { $relSet.Add($rel) }
    }
}

$lines = New-Object System.Collections.Generic.List[string]
# EXPECT_N: one manifest line per tracked path (no directory entries in the status list today).
$expectN = $relSet.Count
foreach ($rel in $relSet) { foreach ($ln in ExpandRel $rel) { if (-not $lines.Contains($ln)) { $lines.Add($ln) } } }
$lines.Sort([System.StringComparer]::Ordinal)
$body = ($lines -join "`n") + "`n"

if ($Mode -eq 'before') {
    # R17 item 3: assert BEFORE writing. A manifest that fails its own count check must not exist.
    $beforeExpect = $relSet.Count
    'MODE=before'
    'EXPECT_N=' + $beforeExpect
    'ACTUAL_N=' + $lines.Count
    $countOk = ($lines.Count -eq $beforeExpect)
    'COUNT_ASSERT=' + $(if ($countOk) { 'PASS' } else { 'FAIL' })
    if (-not $countOk) { 'ABORT=count_mismatch_nothing_written'; exit 3 }
    [System.IO.File]::WriteAllText((Join-Path $unit $Manifest), $body, (New-Object System.Text.UTF8Encoding($false)))
    $b = [System.IO.File]::ReadAllBytes((Join-Path $unit $Manifest))
    $lf = 0; $cr = 0
    foreach ($x in $b) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
    'MANIFEST=' + (Join-Path $unit $Manifest)
    'ENTRIES=' + $lines.Count
    'BYTES=' + $b.Length
    'LF=' + $lf
    'CR=' + $cr
    'SHA=' + (Get-FileHash (Join-Path $unit $Manifest) -Algorithm SHA256).Hash
    exit 0
}

# ---- after ----
$manPath = Join-Path $unit $Manifest
if (-not (Test-Path -LiteralPath $manPath)) { 'ABORT=missing_manifest'; exit 2 }
$old = @{}
foreach ($l in [System.IO.File]::ReadAllLines($manPath)) {
    if ($l -eq '') { continue }
    $p = $l.Split('|')
    $old[$p[0]] = $p[1] + '|' + $p[2]
}
$new = @{}
foreach ($l in $lines) {
    $p = $l.Split('|')
    $new[$p[0]] = $p[1] + '|' + $p[2]
}

$changed = @(); $missing = @(); $appeared = @()
foreach ($k in $old.Keys) {
    if (-not $new.ContainsKey($k)) { $missing += $k; continue }
    if ($old[$k] -ne $new[$k]) { $changed += $k }
}
foreach ($k in $new.Keys) { if (-not $old.ContainsKey($k)) { $appeared += $k } }

$expected = @(
    ('{0}/warning.rs' -f $diag),
    ('{0}/mod.rs' -f $diag),
    ('{0}/lastwarn.rs' -f $diag)
)
$unexpectedChanged = @($changed | Where-Object { $expected -notcontains $_ })
$expectedChanged = @($changed | Where-Object { $expected -contains $_ })

'MODE=after'
'CHANGED_COUNT=' + $changed.Count
$changed | ForEach-Object { 'CHANGED|' + $_ + '|' + $new[$_] }
'EXPECTED_CHANGED_COUNT=' + $expectedChanged.Count
'MISSING_COUNT=' + $missing.Count
$missing | ForEach-Object { 'MISSING|' + $_ }
'APPEARED_COUNT=' + $appeared.Count
$appeared | ForEach-Object { 'APPEARED|' + $_ + '|' + $new[$_] }

$gitNew = @(& $git -C $repo status --porcelain -- third_party/runmat | Where-Object { $_ -ne '' })
$beforeStatus = @([System.IO.File]::ReadAllLines($statusPath) | Where-Object { $_ -ne '' })
$brandNew = @($gitNew | Where-Object { $beforeStatus -notcontains $_ })
'GIT_NEW_ENTRIES=' + $brandNew.Count
$brandNew | ForEach-Object { 'GIT_NEW|' + $_ }

$okExpected = ($expectedChanged.Count -eq 3) -and ($appeared.Count -eq 0)
$okOthers = ($unexpectedChanged.Count -eq 0) -and ($missing.Count -eq 0)
$okGit = ($brandNew.Count -eq 3)
'CHECK_1_THREE_TARGETS_CHANGED=' + $(if ($okExpected) { 'PASS' } else { 'FAIL' })
'CHECK_2_OTHERS_UNTOUCHED=' + $(if ($okOthers) { 'PASS' } else { 'FAIL' })
'CHECK_3_GIT_NEW_IS_EXACTLY_TARGETS=' + $(if ($okGit) { 'PASS' } else { 'FAIL' })
'OVERALL=' + $(if ($okExpected -and $okOthers -and $okGit) { 'PASS' } else { 'FAIL' })
