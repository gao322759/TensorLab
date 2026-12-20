# Apply the DEBUG-LEAK text fix (7 sites) with per-site uniqueness assertions.
# ASCII only (PS 5.1 reads .ps1 as ANSI). Repo path comes in as a parameter.
# NO import edits: the helper is called by its fully qualified path
#   crate::builtins::introspection::class::class_name_for_value(&other)
# which is pub(crate) (runmat-runtime\src\builtins\introspection\class.rs:116).
# Exit code 0 = all 7 sites replaced; 2 = a site was missing or ambiguous (nothing partially applied
# for that file beyond the sites already done -- the receipt lists exactly what changed).
param(
    [Parameter(Mandatory=$true)][string]$Repo,
    [switch]$WhatIf
)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$base = Join-Path $Repo 'third_party\runmat\runmat-runtime\src\builtins\math\linalg\structure'
$helper = 'crate::builtins::introspection::class::class_name_for_value(&other)'

# Each entry: file, unique anchor substring (the format! block), replacement.
$sites = @(
    @{ n = 'bandwidth.rs'; tag = 'bandwidth:339';
       old = "            format!(`n                `"unsupported input type {:?}; expected numeric or logical values`",`n                other`n            ),";
       new = "            format!(`n                `"unsupported input type {}; expected numeric or logical values`",`n                $helper`n            )," },
    @{ n = 'ishermitian.rs'; tag = 'ishermitian:384';
       old = "                        `"unsupported input type {:?}; expected numeric or logical matrix`",`n                        other";
       new = "                        `"unsupported input type {}; expected numeric or logical matrix`",`n                        $helper" },
    @{ n = 'ishermitian.rs'; tag = 'ishermitian:555';
       old = "                `"unsupported input type {:?}; expected numeric or logical values`",`n                other";
       new = "                `"unsupported input type {}; expected numeric or logical values`",`n                $helper" },
    @{ n = 'issymmetric.rs'; tag = 'issymmetric:384';
       old = "                        `"unsupported input type {:?}; expected numeric or logical matrix`",`n                        other";
       new = "                        `"unsupported input type {}; expected numeric or logical matrix`",`n                        $helper" },
    @{ n = 'issymmetric.rs'; tag = 'issymmetric:555';
       old = "                `"unsupported input type {:?}; expected numeric or logical values`",`n                other";
       new = "                `"unsupported input type {}; expected numeric or logical values`",`n                $helper" },
    @{ n = 'symrcm.rs'; tag = 'symrcm:201';
       old = "                `"unsupported input type {:?}; expected numeric or logical values`",`n                other";
       new = "                `"unsupported input type {}; expected numeric or logical values`",`n                $helper" },
    @{ n = 'diagonal_triangular.rs'; tag = 'diagonal_triangular:509';
       old = "                `"unsupported input type {:?}; expected numeric, logical, sparse, complex, or gpuArray matrix`",`n                other";
       new = "                `"unsupported input type {}; expected numeric, logical, sparse, complex, or gpuArray matrix`",`n                $helper" }
)

# Site 1 and 1b overlap (1b is a longer anchor for the same text). Run in order, skip a site whose
# old text is already gone because an earlier site replaced it.
$receipt = New-Object System.Collections.Generic.List[string]
$receipt.Add('#patch debug-leak text fix')
$receipt.Add('#meta at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$receipt.Add('#meta repo=' + $Repo)
$receipt.Add('#meta whatif=' + [bool]$WhatIf)
$receipt.Add('#meta helper=' + $helper)
$applied = 0
$failed = 0
foreach ($s in $sites) {
    $p = Join-Path $base $s.n
    if (-not (Test-Path $p)) { $receipt.Add('MISSING_FILE' + "`t" + $s.tag + "`t" + $p); $failed++; continue }
    $before = [System.IO.File]::ReadAllText($p)
    $beforeBytes = (Get-Item -LiteralPath $p).Length
    $cnt = 0
    $idx = 0
    while (($idx = $before.IndexOf($s.old, $idx, [System.StringComparison]::Ordinal)) -ge 0) { $cnt++; $idx += $s.old.Length }
    if ($cnt -eq 0) {
        # already replaced (another site covered it) or anchor drift
        if ($before.IndexOf($s.new, [System.StringComparison]::Ordinal) -ge 0) {
            $receipt.Add('ALREADY_DONE' + "`t" + $s.tag + "`t" + $s.n); continue
        }
        $receipt.Add('ANCHOR_MISS' + "`t" + $s.tag + "`t" + $s.n); $failed++; continue
    }
    if ($cnt -gt 1) { $receipt.Add(('AMBIGUOUS' + "`t" + $s.tag + "`t" + $s.n + "`tcount=" + $cnt)); $failed++; continue }
    $after = $before.Replace($s.old, $s.new)
    if (-not $WhatIf) {
        [System.IO.File]::WriteAllText($p, $after, $utf8)
    }
    $afterBytes = if ($WhatIf) { $utf8.GetByteCount($after) } else { (Get-Item -LiteralPath $p).Length }
    # 06:04 fix: under -WhatIf the file is NOT written, so Get-FileHash would return the PRE-patch sha
    # and mislabel it "sha_after" (that is why every -WhatIf receipt up to 05:55 showed
    # sha_after == the untouched file's sha). Predict the post-patch sha from the in-memory text
    # instead, using the same encoder the real apply uses.
    $afterSha = if ($WhatIf) {
        $sha256 = [System.Security.Cryptography.SHA256]::Create()
        (($sha256.ComputeHash($utf8.GetBytes($after))) | ForEach-Object { '{0:X2}' -f $_ }) -join ''
    } else { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
    $receipt.Add($s.tag + "`t" + $s.n + "`tbytes " + $beforeBytes + ' -> ' + $afterBytes + "`tsha_after=" + $afterSha + $(if ($WhatIf) { ' (WhatIf: predicted)' } else { '' }))
    $applied++
}
$receipt.Add('#applied=' + $applied + '  failed=' + $failed)
$receipt.Add('#remaining_debug_tokens_in_these_files:')
foreach ($n in ($sites | ForEach-Object { $_.n } | Sort-Object -Unique)) {
    $p = Join-Path $base $n
    $txt = [System.IO.File]::ReadAllText($p)
    $hits = [regex]::Matches($txt, 'unsupported input type \{:\?\}').Count
    $receipt.Add('  ' + $n + "`t" + 'debug_sites_left=' + $hits)
}
$out = Join-Path $Repo ('.tmp\patch_debugleak_' + (Get-Date -Format 'HHmmss') + '.txt')
$outDir = Split-Path -Parent $out
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
[System.IO.File]::WriteAllLines($out, $receipt, $utf8)
$receipt | ForEach-Object { $_ }
Write-Output ('RECEIPT=' + $out)
if ($failed -gt 0) { exit 2 }
exit 0
