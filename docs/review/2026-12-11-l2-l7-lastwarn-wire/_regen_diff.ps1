# ASCII-only. Regenerate diagnostics.diff AFTER the patch has landed in-tree (run inside my window).
# Authoritative result = this regenerated diff + patch\stage\* (full files).
# The pre-landing diff (2,340 B) is the reverted-version snapshot and must be marked SUPERSEDED.
$unit = $PSScriptRoot
$p1 = Split-Path $unit -Parent
$p2 = Split-Path $p1 -Parent
$repo = Split-Path $p2 -Parent
$git = 'C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe'
$dir = Join-Path $repo 'third_party\runmat\runmat-runtime\src\builtins\diagnostics'
$out = Join-Path $unit 'diagnostics.diff'

$head = @'
# AUTHORITATIVE diff for the lastwarn wire patch (regenerated after landing).
# Part 1: tracked-file changes (git diff). Part 2: new file (git diff --no-index, empty base
#         spelled /dev/null -- Git for Windows accepts it; "NUL" was tried and dropped).
# Apply with: plain `git apply` (the new-file hunk is a normal /dev/null -> b/... diff).
'@

$part1 = & $git -C $repo diff -- `
    'third_party/runmat/runmat-runtime/src/builtins/diagnostics/warning.rs' `
    'third_party/runmat/runmat-runtime/src/builtins/diagnostics/mod.rs'
$part2 = & $git -C $repo diff --no-index -- '/dev/null' (Join-Path $dir 'lastwarn.rs')

$text = ($head -join "`n") + "`n" + (($part1 -join "`n")) + "`n" + (($part2 -join "`n")) + "`n"
[System.IO.File]::WriteAllText($out, $text, (New-Object System.Text.UTF8Encoding($false)))

$b = [System.IO.File]::ReadAllBytes($out)
$lf = 0; $cr = 0
foreach ($x in $b) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
'WROTE=' + $out
'BYTES=' + $b.Length
'LF=' + $lf
'CR=' + $cr
'SHA=' + (Get-FileHash $out -Algorithm SHA256).Hash
