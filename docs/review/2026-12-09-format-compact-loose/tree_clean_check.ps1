# Evidence collector for "is the tree clean enough to build FORMAT's acceptance binary?".
# ASCII only (PS 5.1 reads .ps1 as ANSI); the non-ASCII repo path arrives as a parameter.
# READ ONLY: no cargo, no writes outside the output txt it produces in -OutDir.
param(
    [Parameter(Mandatory=$true)][string]$Repo,
    [Parameter(Mandatory=$true)][string]$Tag,
    [Parameter(Mandatory=$true)][string]$OutDir
)
$ErrorActionPreference = 'Stop'
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('TREE_CLEAN_CHECK tag=' + $Tag)
$lines.Add('NOW=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$lines.Add('REPO=' + $Repo)

# --- 1. exclusive window: nobody else may hold cargo/rustc right now
$busy = @(Get-CimInstance Win32_Process -Filter "Name='cargo.exe' or Name='rustc.exe'" -ErrorAction SilentlyContinue)
$lines.Add('ACTIVE_CARGO_RUSTC=' + $busy.Count)
foreach ($b in $busy) {
    $lines.Add(('  pid=' + $b.ProcessId + ' name=' + $b.Name + ' created=' + $b.CreationDate + ' cmd=' + $b.CommandLine))
}

# --- 2. suspect source files: bytes / mtime / sha256 (the FORMAT four + the K13 dump host +
#        the two kernel files a publish/diagnostic patch would touch)
$rel = @(
    'third_party\runmat\runmat-vm\src\interpreter\runner.rs',
    'third_party\runmat\runmat-vm\src\call\builtins.rs',
    'third_party\runmat\runmat-vm\src\runtime\workspace.rs',
    'third_party\runmat\runmat-core\src\session\run.rs',
    'third_party\runmat\runmat-core\src\session\workspace.rs',
    'third_party\runmat\runmat-core\src\tests.rs',
    'third_party\runmat\runmat-runtime\src\console.rs',
    'third_party\runmat\runmat-runtime\src\builtins\io\format.rs',
    'third_party\runmat\runmat-value\src\display.rs',
    'third_party\runmat\runmat-value\src\lib.rs'
)
$lines.Add('--- FILES (bytes / mtime / sha256) ---')
foreach ($r in $rel) {
    $p = Join-Path $Repo $r
    if (-not (Test-Path $p)) { $lines.Add('MISSING ' + $r); continue }
    $fi = Get-Item -LiteralPath $p
    $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    $lines.Add(('{0}  bytes={1}  mtime={2}  sha256={3}' -f $r, $fi.Length, $fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), $h))
}

# --- 3. diagnostic-patch markers. The DECISIVE tests are K13_DUMP / K13DUMP (numeric's read-only
#        dump patch is compiled in behind std::env::var_os("K13_DUMP") and prints "K13DUMP ..." to
#        stderr) plus whole-file sha256 equality with .tmp\k13\s3\runner.rs.before.
#        Correction 2026-12-09 02:49: the clean baseline runner.rs.before (92,170 B, sha 22C529FB...)
#        contains ZERO k13_* identifiers, so k13_* counts are ALSO decisive -- an earlier note in
#        this file claiming the baseline already carried them was wrong; the hits I saw at 02:38
#        came from the patch having been copied back over runner.rs between two of my own reads.
$lines.Add('--- MARKER COUNTS in third_party\runmat (vm/core/runtime) ---')
$markers = @('K13_DUMP', 'K13DUMP', 'k13_caller_sid', 'k13_callee', 'k13_', 'dbg!(')
$scanDirs = @(
    'third_party\runmat\runmat-vm\src',
    'third_party\runmat\runmat-core\src',
    'third_party\runmat\runmat-runtime\src'
)
foreach ($d in $scanDirs) {
    $full = Join-Path $Repo $d
    if (-not (Test-Path $full)) { $lines.Add('MISSING_DIR ' + $d); continue }
    foreach ($m in $markers) {
        $hits = @(Get-ChildItem -LiteralPath $full -Recurse -File -Filter '*.rs' | Select-String -SimpleMatch -Pattern $m -ErrorAction SilentlyContinue)
        $lines.Add(('{0}  marker={1}  hits={2}' -f $d, $m, $hits.Count))
        foreach ($h in $hits) { $lines.Add(('    ' + $h.Path + ':' + $h.LineNumber)) }
    }
}

# --- 4. what the last build left behind (numeric's dump build log, if any)
$lines.Add('--- .tmp build/done files (newest 12) ---')
$tmpRoot = Join-Path $Repo '.tmp'
if (Test-Path $tmpRoot) {
    $cand = @()
    foreach ($pat in @('done*.txt', '*.done.txt', 'build_dump*.log', 'build_dump*.err.log')) {
        $cand += @(Get-ChildItem -LiteralPath $tmpRoot -Recurse -File -Filter $pat -ErrorAction SilentlyContinue)
    }
    foreach ($c in ($cand | Sort-Object FullName -Unique | Sort-Object LastWriteTime -Descending | Select-Object -First 12)) {
        $lines.Add(('{0}  bytes={1}  mtime={2}' -f $c.FullName, $c.Length, $c.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))
    }
}

if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
$out = Join-Path $OutDir ('tree_clean_' + $Tag + '.txt')
[System.IO.File]::WriteAllLines($out, $lines, (New-Object System.Text.UTF8Encoding($false)))
Write-Output ('WROTE=' + $out)
$lines | ForEach-Object { $_ }
