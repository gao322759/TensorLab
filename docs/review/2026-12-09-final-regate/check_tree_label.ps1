# check_tree_label.ps1 v2 -- tag every toolbox_compare run with WHICH TREE it used.
#
# WHY: a compare result is bound to BOTH the exe AND the m tree. The m tree does
# change (spfun.m, CHAR entry, visibility fix), so an old result no longer
# describes the current tree. Section reports also contain non-deterministic
# content (archive timestamp, tempname), so bytes/sha of a report can NOT prove
# "the result is unchanged". The only artifact that answers "which tree did this
# run use" is a fingerprint taken BEFORE the run and stored with the result.
#
# RULE: a compare result without TREE_LABEL is NOT accepted.
#
# v2 changes (Leader review 2026-12-09 22:13):
#   1) coverage widened: fingerprint now walks EVERY file under the base, excluding
#      target/, .git/, node_modules/.  v1 only hashed *.m and *.rs, so editing
#      Cargo.toml / build.rs / Cargo.lock would NOT move the fingerprint.
#      (For the m tree *.m and "every file" coincide: toolbox\**\*.m == all files
#       that matter, and it is read from DISK, never from git.)
#   2) -SelfTest added: mutation probe. A fingerprint that returns a constant and
#      a fingerprint on an unchanged tree produce IDENTICAL output, so an unchanged
#      pair of readings proves nothing. The probe copies the tree, flips one byte,
#      and requires the fp to move.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File check_tree_label.ps1 [-Tag seg28b]
#   powershell -NoProfile -ExecutionPolicy Bypass -File check_tree_label.ps1 -SelfTest
#
# Fingerprint definition (third party can recompute):
#   fp = sha256( join(CRLF, sorted "relpath<TAB>bytes<TAB>sha256") )
#   relpath is relative to the base, separator normalized to '/'
#   sort is Ordinal (not locale dependent)
#   excluded path segments: target, .git, node_modules
#
# This file is intentionally ASCII-only: Windows PowerShell 5.1 reads a BOM-less
# .ps1 with the ANSI codepage (GBK here) and would mangle non-ASCII literals such
# as a project path. Root is therefore derived from $PSScriptRoot.

param(
    [string]$Root     = '',
    [string]$Tag      = '',
    [switch]$SelfTest,
    [switch]$SkipExe,
    [switch]$KeepTemp
)

$ErrorActionPreference = 'Stop'

$ExcludedSegments = @('\target\', '\.git\', '\node_modules\')

function Get-TreeFingerprint {
    param([string]$Base)
    if (-not (Test-Path -LiteralPath $Base)) { return 'MISSING' }
    $rows = New-Object System.Collections.Generic.List[string]
    foreach ($f in (Get-ChildItem -LiteralPath $Base -Recurse -File -Force)) {
        $full = $f.FullName
        $skip = $false
        foreach ($seg in $ExcludedSegments) { if ($full.IndexOf($seg, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $skip = $true; break } }
        if ($skip) { continue }
        $rel = $full.Substring($Base.Length).TrimStart('\').Replace('\', '/')
        $h = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash.ToLower()
        $rows.Add("$rel`t$($f.Length)`t$h")
    }
    if ($rows.Count -eq 0) { return 'EMPTY' }
    $arr = $rows.ToArray()
    [Array]::Sort($arr, [StringComparer]::Ordinal)
    $payload = ($arr -join "`r`n")
    $sha = [Security.Cryptography.SHA256]::Create()
    return (($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($payload)) | ForEach-Object { $_.ToString('x2') }) -join '')
}

function Get-TreeFileCount {
    param([string]$Base)
    if (-not (Test-Path -LiteralPath $Base)) { return 0 }
    $n = 0
    foreach ($f in (Get-ChildItem -LiteralPath $Base -Recurse -File -Force)) {
        $full = $f.FullName
        $skip = $false
        foreach ($seg in $ExcludedSegments) { if ($full.IndexOf($seg, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $skip = $true; break } }
        if (-not $skip) { $n++ }
    }
    return $n
}

if ($SelfTest) {
    $realRoot = if ($Root -ne '') { $Root } else { (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\..')).Path }
    $tmp = Join-Path $env:TEMP ("tl_fp_selftest_" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    try {
        # 1) copy the REAL m tree (disk truth, not git)
        $srcM = Join-Path $realRoot 'toolbox'
        $dstM = Join-Path $tmp 'toolbox'
        Copy-Item -LiteralPath $srcM -Destination $dstM -Recurse -Force
        # 2) runmat side: copy real *.rs subset (keeps structure, avoids multi-GB target/)
        $srcR = Join-Path $realRoot 'third_party\runmat'
        $dstR = Join-Path $tmp 'third_party\runmat'
        New-Item -ItemType Directory -Path $dstR -Force | Out-Null
        $rsFiles = Get-ChildItem -LiteralPath $srcR -Recurse -File -Filter '*.rs' -Force |
            Where-Object { $_.FullName -notmatch '\\target\\' } | Select-Object -First 40
        foreach ($f in $rsFiles) {
            $rel = $f.FullName.Substring($srcR.Length).TrimStart('\')
            $tgt = Join-Path $dstR $rel
            $dir = Split-Path $tgt -Parent
            if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
            Copy-Item -LiteralPath $f.FullName -Destination $tgt -Force
        }

        $fpM0 = Get-TreeFingerprint -Base $dstM
        $fpR0 = Get-TreeFingerprint -Base $dstR
        $nM0  = Get-TreeFileCount   -Base $dstM
        $nR0  = Get-TreeFileCount   -Base $dstR

        # 3) flip ONE byte in one m file (append a space -> size changes by 1)
        $victim = Get-ChildItem -LiteralPath $dstM -Recurse -File -Filter '*.m' |
            Sort-Object FullName | Select-Object -First 1
        $bytes = [IO.File]::ReadAllBytes($victim.FullName)
        $new   = New-Object byte[] ($bytes.Length + 1)
        [Array]::Copy($bytes, $new, $bytes.Length)
        $new[$bytes.Length] = 0x20
        [IO.File]::WriteAllBytes($victim.FullName, $new)
        # 4) flip ONE byte in one rs file
        $victimR = Get-ChildItem -LiteralPath $dstR -Recurse -File -Filter '*.rs' |
            Sort-Object FullName | Select-Object -First 1
        if ($victimR) {
            $b2 = [IO.File]::ReadAllBytes($victimR.FullName)
            $n2 = New-Object byte[] ($b2.Length + 1)
            [Array]::Copy($b2, $n2, $b2.Length)
            $n2[$b2.Length] = 0x20
            [IO.File]::WriteAllBytes($victimR.FullName, $n2)
        }

        $fpM1 = Get-TreeFingerprint -Base $dstM
        $fpR1 = Get-TreeFingerprint -Base $dstR
        $nM1  = Get-TreeFileCount   -Base $dstM

        $okM = ($fpM0 -ne $fpM1)
        $okR = ($fpR0 -ne $fpR1)
        "MUTATION_PROBE_M tree_files_before=$nM0 tree_files_after=$nM1"
        "MUTATION_PROBE_M victim=$(Split-Path $victim.FullName -Leaf) delta_bytes=+1"
        "MUTATION_PROBE_M fp_before=$fpM0"
        "MUTATION_PROBE_M fp_after =$fpM1"
        "MUTATION_PROBE_M changed=$okM"
        "MUTATION_PROBE_R tree_files_before=$nR0"
        "MUTATION_PROBE_R victim=$( if ($victimR) { Split-Path $victimR.FullName -Leaf } else { 'NONE' } ) delta_bytes=+1"
        "MUTATION_PROBE_R fp_before=$fpR0"
        "MUTATION_PROBE_R fp_after =$fpR1"
        "MUTATION_PROBE_R changed=$okR"
        "MUTATION_PROBE_VERDICT both_changed=$($okM -and $okR)"

        $outDir = Join-Path $realRoot 'docs\review\2026-12-09-final-regate\raw'
        if (Test-Path -LiteralPath $outDir) {
            $ts = (Get-Date).ToString('yyyyMMdd-HHmmss')
            $f = Join-Path $outDir "TREE-LABEL-MUTATION-PROBE-$ts.txt"
            $body = @(
                "# TREE_LABEL sensitivity self-test (mutation probe)",
                "# purpose: an unchanged pair of readings and a constant-returning script look IDENTICAL.",
                "#          this probe flips ONE byte and requires the fingerprint to move.",
                "",
                "real_root=$realRoot",
                "temp_root=$tmp",
                "m_tree_files=$nM0  (copy of $realRoot\toolbox, disk truth, target/.git/node_modules excluded)",
                "runmat_rs_files=$nR0  (first 40 *.rs of $realRoot\third_party\runmat, target/ excluded)",
                "",
                "m_tree_fp_before=$fpM0",
                "m_tree_fp_after =$fpM1",
                "m_tree_victim=$(Split-Path $victim.FullName -Leaf)  mutation=append 0x20 (+1 byte)",
                "m_tree_changed=$okM",
                "",
                "runmat_tree_fp_before=$fpR0",
                "runmat_tree_fp_after =$fpR1",
                "runmat_tree_victim=$( if ($victimR) { Split-Path $victimR.FullName -Leaf } else { 'NONE' } )  mutation=append 0x20 (+1 byte)",
                "runmat_tree_changed=$okR",
                "",
                "verdict_both_changed=$($okM -and $okR)"
            )
            [IO.File]::WriteAllText($f, ($body -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
            "WROTE $f ($((Get-Item $f).Length) B)"
        }
    }
    finally {
        if (-not $KeepTemp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    }
    return
}

if ($Root -eq '') {
    $Root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\..')).Path
}
if (-not (Test-Path -LiteralPath $Root)) { throw "root not found: $Root" }

$exePath = Join-Path $Root 'target\debug\tensorlab.exe'
if (Test-Path -LiteralPath $exePath) {
    $exeSha = (Get-FileHash -LiteralPath $exePath -Algorithm SHA256).Hash.ToLower()
    $exeLen = (Get-Item -LiteralPath $exePath).Length
} elseif ($SkipExe) {
    $exeSha = 'SKIPPED'
    $exeLen = 'SKIPPED'
} else {
    throw "exe missing: $exePath"
}

$baseM = Join-Path $Root 'toolbox'
$baseR = Join-Path $Root 'third_party\runmat'
$mFp = Get-TreeFingerprint -Base $baseM
$rFp = Get-TreeFingerprint -Base $baseR
$mN  = Get-TreeFileCount   -Base $baseM
$rN  = Get-TreeFileCount   -Base $baseR

$ts   = (Get-Date).ToString('yyyyMMdd-HHmmss')
$line = "TREE_LABEL exe=$exeSha exe_bytes=$exeLen m_tree=$mFp m_tree_files=$mN runmat_tree=$rFp runmat_tree_files=$rN ts=$ts"
if ($Tag -ne '') { $line = "$line tag=$Tag" }
$line

$outDir = Join-Path $Root 'docs\review\2026-12-09-final-regate\raw'
if (Test-Path -LiteralPath $outDir) {
    $suffix  = if ($Tag -ne '') { "-$Tag" } else { '' }
    $outFile = Join-Path $outDir "TREE-LABEL-$ts$suffix.txt"
    $body = @(
        $line,
        '',
        "root=$Root",
        "exe=$exePath",
        "m_tree_base=$baseM  files=$mN  coverage=ALL FILES (excluding target/.git/node_modules)",
        "runmat_tree_base=$baseR  files=$rN  coverage=ALL FILES (excluding target/.git/node_modules)",
        'fingerprint = sha256( join(CRLF, sorted "relpath<TAB>bytes<TAB>sha256") ), relpath uses /, Ordinal sort',
        'note = the m tree is read from DISK, never from git. Being tracked is NOT proof of retrievability; only a snapshot is.',
        "reproduce = powershell -NoProfile -ExecutionPolicy Bypass -File check_tree_label.ps1 -Tag $Tag",
        "selftest  = powershell -NoProfile -ExecutionPolicy Bypass -File check_tree_label.ps1 -SelfTest"
    )
    [IO.File]::WriteAllText($outFile, ($body -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
    "WROTE $outFile ($((Get-Item $outFile).Length) B)"
}
