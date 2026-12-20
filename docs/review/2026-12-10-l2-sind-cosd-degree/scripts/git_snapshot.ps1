<#
git_snapshot.ps1 - working-tree snapshot / line diff for third_party/runmat.

Purpose: team-leader ruled "option A" (2026-12-10 20:27): the PRE snapshot must be
taken at the moment the build window is handed over, BEFORE the three .rs files are
swapped in. This script makes that capture single-command, so nothing is hand-typed
under time pressure.

ASCII ONLY on purpose. PS 5.1 reads a BOM-less .ps1 as ANSI; CJK literals would be
mangled and can break parsing. All paths are derived from $PSScriptRoot.

Run:
  powershell -ExecutionPolicy Bypass -File scripts\git_snapshot.ps1 -Mode snapshot -Tag pre
  powershell -ExecutionPolicy Bypass -File scripts\git_snapshot.ps1 -Mode snapshot -Tag post
  powershell -ExecutionPolicy Bypass -File scripts\git_snapshot.ps1 -Mode diff -Pre <f> -Post <f>
  powershell -ExecutionPolicy Bypass -File scripts\git_snapshot.ps1 -Mode selftest

Exit codes:
  0 = OK
  1 = tool/internal failure (git missing, file missing)
  2 = STOP - baseline not clean, do NOT Move-Item, report to team-leader
#>
[CmdletBinding()]
param(
    [ValidateSet('snapshot', 'diff', 'selftest')]
    [string]$Mode = 'snapshot',

    [ValidateSet('pre', 'post')]
    [string]$Tag = 'pre',

    [string]$Root = '',

    [string]$GitExe = 'C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe',

    [string]$Out = '',

    [string]$Pre = '',

    [string]$Post = ''
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0

$ReviewDir = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
if ([string]::IsNullOrWhiteSpace($Root)) {
    $Root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..\..'))
}
$SubPath = 'third_party/runmat'

# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------
function Write-TextNoBom {
    param([string]$Path, [string[]]$Lines)
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $nl = "`n"
    $text = ($Lines -join $nl) + $nl
    [System.IO.File]::WriteAllText($Path, $text, $utf8)
}

function Out-Line {
    param([string]$Text)
    [Console]::Out.WriteLine($Text)
}

function Out-Lines {
    param($Lines)
    foreach ($l in $Lines) { [Console]::Out.WriteLine([string]$l) }
}

function Get-IndexTrio {
    param([string]$RepoRoot)
    $p = Join-Path $RepoRoot '.git\index'
    if (-not (Test-Path -LiteralPath $p)) {
        return [pscustomobject]@{ Exists = $false; Bytes = -1; Sha = 'ABSENT'; Mtime = 'ABSENT' }
    }
    $b = [System.IO.File]::ReadAllBytes($p)
    return [pscustomobject]@{
        Exists = $true
        Bytes  = $b.Length
        Sha    = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
        Mtime  = (Get-Item -LiteralPath $p).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff')
    }
}

function Invoke-Git {
    param([string]$Exe, [string]$RepoRoot, [string[]]$GitArgs)
    # Native-exe capture via cmd redirection: under PS 5.1 a bare "2>&1" turns stderr
    # into ErrorRecord objects, and with $ErrorActionPreference='Stop' that aborts the
    # script even on a benign git warning. Redirecting to files keeps stdout/stderr
    # apart and gives a trustworthy $LASTEXITCODE.
    $tmpOut = [System.IO.Path]::GetTempFileName()
    $tmpErr = [System.IO.Path]::GetTempFileName()
    $all = @('-C', $RepoRoot, '--no-optional-locks') + $GitArgs
    $quoted = ($all | ForEach-Object { '"' + $_ + '"' }) -join ' '
    $cmdLine = '"' + $Exe + '" ' + $quoted + ' 1> "' + $tmpOut + '" 2> "' + $tmpErr + '"'
    $null = cmd.exe /c $cmdLine
    $code = $LASTEXITCODE
    $lines = @()
    if (Test-Path -LiteralPath $tmpOut) {
        $txt = [System.IO.File]::ReadAllText($tmpOut, [System.Text.Encoding]::UTF8)
        if ($txt.Length -gt 0) {
            $lines = @($txt -split "`r?`n")
            while ($lines.Count -gt 0 -and $lines[$lines.Count - 1] -eq '') {
                if ($lines.Count -eq 1) { $lines = @() } else { $lines = $lines[0..($lines.Count - 2)] }
            }
        }
    }
    $errText = ''
    if (Test-Path -LiteralPath $tmpErr) {
        $errText = [System.IO.File]::ReadAllText($tmpErr, [System.Text.Encoding]::UTF8)
    }
    Remove-Item -LiteralPath $tmpOut, $tmpErr -Force -ErrorAction SilentlyContinue
    return [pscustomobject]@{ ExitCode = $code; Lines = $lines; Stderr = $errText }
}

# Positive control: the PRE snapshot MUST contain exactly one modified entry whose
# path ends in tensor.rs (the protected debug-leak file). Any other shape means the
# baseline was touched by somebody else -> STOP.
# Porcelain v1 line shape is "XY path" (X=index, Y=worktree). Only " M" counts as an
# unstaged modification; "??" (untracked), " D" (deleted), "M " / "MM" (something
# staged, i.e. the index moved) must all FAIL.
function Measure-TensorControl {
    param([string[]]$StatusLines)
    $mod = @()
    $anyTensor = @()
    foreach ($raw in $StatusLines) {
        $l = ([string]$raw).TrimEnd()
        if ($l -match '^ M (\S*tensor\.rs)$') { $mod += $Matches[1] }
        if ($l -match '^.. (\S*tensor\.rs)$') { $anyTensor += $l }
    }
    return [pscustomobject]@{
        Modified = $mod
        ModCount = $mod.Count
        AnyCount = $anyTensor.Count
        AnyLines = $anyTensor
        Pass     = ($mod.Count -eq 1)
    }
}

# Which added lines are allowed between PRE and POST: only the three files this
# order may touch, and only in the exact trigonometry directory. A bare
# "sind.rs anywhere under runmat" would let a same-named file elsewhere slip
# through - selftest case 'under-core' pins this.
$script:TrigPrefix = 'third_party/runmat/runmat-runtime/src/builtins/math/trigonometry/'

function Test-ChangedRsLine {
    param([string]$Line)
    $l = ([string]$Line).TrimEnd()
    $pat = '^ M ' + [regex]::Escape($script:TrigPrefix) + '(sind|cosd|degree_helpers)\.rs$'
    return ($l -match $pat)
}

# ---------------------------------------------------------------------------
# selftest - validates the two load-bearing predicates without touching git
# ---------------------------------------------------------------------------
function Invoke-SelfTest {
    $fails = @()
    $buf = New-Object System.Collections.Generic.List[string]
    $cases = @(
        @{ Name = 'clean-with-tensor'; Lines = @(' M third_party/runmat/runmat-runtime/src/value/tensor.rs'); ExpectPass = $true },
        @{ Name = 'no-tensor-at-all'; Lines = @('?? third_party/runmat/newfile.rs'); ExpectPass = $false },
        @{ Name = 'tensor-untracked'; Lines = @('?? third_party/runmat/runmat-runtime/src/value/tensor.rs'); ExpectPass = $false },
        @{ Name = 'tensor-deleted'; Lines = @(' D third_party/runmat/runmat-runtime/src/value/tensor.rs'); ExpectPass = $false },
        @{ Name = 'two-tensor-entries'; Lines = @(' M a/tensor.rs', ' M b/tensor.rs'); ExpectPass = $false },
        @{ Name = 'tensor-and-unrelated'; Lines = @(' M a/tensor.rs', ' M a/other.rs'); ExpectPass = $true }
    )
    foreach ($c in $cases) {
        $r = Measure-TensorControl -StatusLines $c.Lines
        $ok = ($r.Pass -eq $c.ExpectPass)
        if (-not $ok) { $fails += ("ctrl:" + $c.Name) }
        $tag = 'PASS'
        if (-not $ok) { $tag = 'FAIL' }
        $buf.Add("ctrl[$($c.Name)] measured=$($r.Pass) expected=$($c.ExpectPass) -> $tag")
    }
    $rs = @(
        @{ Name = 'sind-target'; Line = ' M third_party/runmat/runmat-runtime/src/builtins/math/trigonometry/sind.rs'; Want = $true },
        @{ Name = 'cosd-target'; Line = ' M third_party/runmat/runmat-runtime/src/builtins/math/trigonometry/cosd.rs'; Want = $true },
        @{ Name = 'helpers-target'; Line = ' M third_party/runmat/runmat-runtime/src/builtins/math/trigonometry/degree_helpers.rs'; Want = $true },
        @{ Name = 'other-mod'; Line = ' M third_party/runmat/runmat-runtime/src/builtins/math/trigonometry/tand.rs'; Want = $false },
        @{ Name = 'untracked-target'; Line = '?? third_party/runmat/runmat-runtime/src/builtins/math/trigonometry/sind.rs'; Want = $false },
        @{ Name = 'trailing-space'; Line = ' M third_party/runmat/runmat-runtime/src/builtins/math/trigonometry/sind.rs '; Want = $true },
        @{ Name = 'under-core'; Line = ' M third_party/runmat/runmat-core/src/sind.rs'; Want = $false }
    )
    foreach ($c in $rs) {
        $m = Test-ChangedRsLine -Line $c.Line
        $ok = ($m -eq $c.Want)
        if (-not $ok) { $fails += ("rs:" + $c.Name) }
        $tag = 'PASS'
        if (-not $ok) { $tag = 'FAIL' }
        $buf.Add("rsline[$($c.Name)] measured=$m expected=$($c.Want) -> $tag")
    }
    $buf.Add('')
    $code = 0
    if ($fails.Count -eq 0) {
        $buf.Add("SELFTEST_VERDICT=OK cases=$($cases.Count + $rs.Count) fails=0")
    } else {
        $buf.Add("SELFTEST_VERDICT=FAIL fails=$($fails -join ',')")
        $code = 1
    }
    Out-Lines $buf
    return $code
}

# ---------------------------------------------------------------------------
# snapshot
# ---------------------------------------------------------------------------
function Invoke-Snapshot {
    if (-not (Test-Path -LiteralPath $GitExe)) {
        Out-Line "ERROR git-not-found: $GitExe"; return 1
        # (duplicate return removed)
    }
    if (-not (Test-Path -LiteralPath (Join-Path $Root $SubPath))) {
        Out-Line "ERROR subpath-not-found: $(Join-Path $Root $SubPath)"; return 1
        # (duplicate return removed)
    }
    if ([string]::IsNullOrWhiteSpace($Out)) {
        $Out = Join-Path $ReviewDir ("git-snapshot-" + $Tag + ".txt")
    }

    $stamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' ' + (Get-Date).ToString('zzz')
    $verLine = Invoke-Git -Exe $GitExe -RepoRoot $Root -GitArgs @('--version')
    $headLine = Invoke-Git -Exe $GitExe -RepoRoot $Root -GitArgs @('rev-parse', 'HEAD')
    $statusLine = Invoke-Git -Exe $GitExe -RepoRoot $Root -GitArgs @('status', '--porcelain', '--', $SubPath)
    $idx = Get-IndexTrio -RepoRoot $Root

    $buf = New-Object System.Collections.Generic.List[string]
    $buf.Add('# git working-tree snapshot - TensorLab / third_party/runmat')
    $buf.Add('# generated by scripts\git_snapshot.ps1 (ASCII, LF, no BOM)')
    $buf.Add("tag=$Tag")
    $buf.Add("captured_at=$stamp")
    $buf.Add("workdir=$Root")
    $buf.Add("git_exe=$GitExe")
    $buf.Add(('git_version=' + ($verLine.Lines -join ' ')))
    $buf.Add('cmd_used=git -C <workdir> --no-optional-locks status --porcelain -- ' + $SubPath)
    $buf.Add('')
    $buf.Add('## A. rev-parse HEAD')
    $buf.Add('HEAD=' + ($headLine.Lines -join ' '))
    $buf.Add('rev_parse_exit=' + $headLine.ExitCode)
    $buf.Add('')
    $buf.Add('## B. status --porcelain -- third_party/runmat  (RAW, one line per entry)')
    $buf.Add('status_exit=' + $statusLine.ExitCode)
    $buf.Add('entry_count=' + $statusLine.Lines.Count)
    $buf.Add('--8<-- raw begin --8<--')
    foreach ($l in $statusLine.Lines) { $buf.Add($l) }
    $buf.Add('--8<-- raw end --8<--')
    $buf.Add('')
    $buf.Add('## C. .git\index triple (must be IDENTICAL between pre and post)')
    $buf.Add('index_exists=' + $idx.Exists)
    $buf.Add('index_bytes=' + $idx.Bytes)
    $buf.Add('index_sha256=' + $idx.Sha)
    $buf.Add('index_mtime=' + $idx.Mtime)
    $buf.Add('')

    $ctrl = Measure-TensorControl -StatusLines $statusLine.Lines
    $buf.Add('## D. positive control: exactly one modified entry ending in tensor.rs')
    $buf.Add('C1_mod_count=' + $ctrl.ModCount)
    foreach ($m in $ctrl.Modified) { $buf.Add('C1_path=' + $m) }
    $c1 = 'FAIL'
    if ($ctrl.Pass) { $c1 = 'PASS' }
    $buf.Add('C1_RESULT=' + $c1)
    $buf.Add('')

    $stops = @()
    if ($statusLine.ExitCode -ne 0) { $stops += 'git-status-exit' }
    if ($headLine.ExitCode -ne 0) { $stops += 'git-rev-parse-exit' }
    if ($Tag -eq 'pre' -and -not $ctrl.Pass) { $stops += 'C1-baseline-not-clean' }

    if ($Tag -eq 'pre') {
        $buf.Add('## E. target .rs hashes vs recorded baseline (pre only)')
        $base = @{
            'sind.rs'            = 'EB3A2070B381CC13576A9E4CDBAECE0B1EBBA6752D2DB43876EF3E928E2488B4'
            'cosd.rs'            = '4A5F7FD6FABA9701543BB6AACE5B3FF33941E13CC5E19895669DCBA83B95BE5F'
            'degree_helpers.rs'  = '212081EAE0A88E7B6CFBE7D0356C4CDF679844640ABEAABC694E3FF85F3D70B0'
        }
        $trig = Join-Path $Root 'third_party\runmat\runmat-runtime\src\builtins\math\trigonometry'
        foreach ($k in @('sind.rs', 'cosd.rs', 'degree_helpers.rs')) {
            $p = Join-Path $trig $k
            if (Test-Path -LiteralPath $p) {
                $actual = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
                $same = ($actual -eq $base[$k])
                $buf.Add("E $k expected=$($base[$k]) actual=$actual MATCH=$same")
                if (-not $same) { $stops += ('E-mismatch-' + $k) }
            } else {
                $buf.Add("E $k MISSING")
                $stops += ('E-missing-' + $k)
            }
        }
        $buf.Add('')
    }

    $verdict = 'OK'
    if ($stops.Count -gt 0) { $verdict = 'STOP' }
    $buf.Add('## F. verdict')
    $buf.Add('SNAPSHOT_VERDICT=' + $verdict)
    if ($stops.Count -gt 0) { $buf.Add('STOP_REASONS=' + ($stops -join ',')) }
    $buf.Add('rule=if SNAPSHOT_VERDICT!=OK then DO NOT Move-Item; report to team-leader')

    Write-TextNoBom -Path $Out -Lines $buf.ToArray()
    Out-Lines $buf
    Out-Line ''
    Out-Line ("written=" + $Out)
    if ($verdict -eq 'OK') { return 0 }
    return 2
}

# ---------------------------------------------------------------------------
# diff - pre vs post, line by line
# ---------------------------------------------------------------------------
function Read-RawBlock {
    param([string]$Path)
    $raw = Get-Content -LiteralPath $Path -Encoding UTF8
    $res = @{ Lines = @(); IndexBytes = ''; IndexSha = ''; C1 = ''; Head = ''; CapturedAt = ''; Tag = '' }
    $inBlock = $false
    foreach ($l in $raw) {
        if ($l -eq '--8<-- raw begin --8<--') { $inBlock = $true; continue }
        if ($l -eq '--8<-- raw end --8<--') { $inBlock = $false; continue }
        if ($inBlock) { $res.Lines += $l }
        if ($l -match '^index_bytes=(.*)$') { $res.IndexBytes = $Matches[1] }
        if ($l -match '^index_sha256=(.*)$') { $res.IndexSha = $Matches[1] }
        if ($l -match '^C1_RESULT=(.*)$') { $res.C1 = $Matches[1] }
        if ($l -match '^HEAD=(.*)$') { $res.Head = $Matches[1] }
        if ($l -match '^captured_at=(.*)$') { $res.CapturedAt = $Matches[1] }
        if ($l -match '^tag=(.*)$') { $res.Tag = $Matches[1] }
    }
    return [pscustomobject]$res
}

function Invoke-Diff {
    if (-not (Test-Path -LiteralPath $Pre)) { Out-Line ("ERROR pre-not-found: " + $Pre); return 1 }
    if (-not (Test-Path -LiteralPath $Post)) { Out-Line ("ERROR post-not-found: " + $Post); return 1 }
    $a = Read-RawBlock -Path $Pre
    $b = Read-RawBlock -Path $Post

    $buf = New-Object System.Collections.Generic.List[string]
    $buf.Add('# line-by-line diff: pre vs post (third_party/runmat working tree)')
    $buf.Add('pre=' + $Pre)
    $buf.Add('pre_captured_at=' + $a.CapturedAt)
    $buf.Add('pre_head=' + $a.Head)
    $buf.Add('post=' + $Post)
    $buf.Add('post_captured_at=' + $b.CapturedAt)
    $buf.Add('post_head=' + $b.Head)
    $buf.Add('')
    $buf.Add('## index triple pre vs post (side evidence: nobody ran git add)')
    $idxSame = (($a.IndexBytes -eq $b.IndexBytes) -and ($a.IndexSha -eq $b.IndexSha))
    $buf.Add('pre_index_bytes=' + $a.IndexBytes + ' pre_index_sha256=' + $a.IndexSha)
    $buf.Add('post_index_bytes=' + $b.IndexBytes + ' post_index_sha256=' + $b.IndexSha)
    $buf.Add('INDEX_IDENTICAL=' + $idxSame)
    $buf.Add('')
    $buf.Add('## positive control carried over')
    $buf.Add('pre_C1=' + $a.C1 + ' post_C1=' + $b.C1)
    $buf.Add('')
    $buf.Add('## B-section line diff')
    $added = @()
    $removed = @()
    foreach ($l in $b.Lines) { if ($a.Lines -notcontains $l) { $added += $l } }
    foreach ($l in $a.Lines) { if ($b.Lines -notcontains $l) { $removed += $l } }
    $buf.Add('added_count=' + $added.Count)
    foreach ($l in $added) { $buf.Add('+ ' + $l) }
    $buf.Add('removed_count=' + $removed.Count)
    foreach ($l in $removed) { $buf.Add('- ' + $l) }

    $badAdded = @()
    foreach ($l in $added) { if (-not (Test-ChangedRsLine -Line $l)) { $badAdded += $l } }
    $buf.Add('')
    $buf.Add('## verdict')
    $buf.Add('added_only_targets=' + ($badAdded.Count -eq 0))
    $buf.Add('added_equals_three=' + ($added.Count -eq 3))
    $buf.Add('removed_zero=' + ($removed.Count -eq 0))
    $ok = ($badAdded.Count -eq 0) -and ($added.Count -eq 3) -and ($removed.Count -eq 0) -and $idxSame
    $verdict = 'NOT_OK'
    if ($ok) { $verdict = 'OK' }
    $buf.Add('DIFF_VERDICT=' + $verdict)
    $buf.Add('rule=OK requires added==3 target .rs lines, removed==0, INDEX_IDENTICAL=True')

    $dest = Join-Path $ReviewDir 'git-snapshot-diff.txt'
    Write-TextNoBom -Path $dest -Lines $buf.ToArray()
    Out-Lines $buf
    Out-Line ''
    Out-Line ("written=" + $dest)
    if ($ok) { return 0 }
    return 2
}

switch ($Mode) {
    'selftest' { exit (Invoke-SelfTest) }
    'snapshot' { exit (Invoke-Snapshot) }
    'diff'     { exit (Invoke-Diff) }
}
