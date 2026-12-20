# .m tree fingerprint: one line per .m file (path / bytes / sha256) plus a manifest digest.
# Used to prove that any .m churn during a run is explainable by another owner's declared change
# window, because "format compact/loose" has nothing to do with .m content.
# READ ONLY. ASCII only (PS 5.1 reads .ps1 as ANSI); non-ASCII paths arrive as parameters.
param(
    [Parameter(Mandatory=$true)][string]$Repo,
    [Parameter(Mandatory=$true)][string]$Tag,
    [Parameter(Mandatory=$true)][string]$OutDir,
    [string]$ExcludeRels = 'target,.tmp,docs\review,third_party'
)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$excl = @()
foreach ($e in ($ExcludeRels -split ',')) { if (-not [string]::IsNullOrWhiteSpace($e)) { $excl += (Join-Path $Repo $e.Trim()) } }

$all = @(Get-ChildItem -LiteralPath $Repo -Recurse -File -Filter '*.m' -ErrorAction SilentlyContinue)
$kept = New-Object System.Collections.Generic.List[object]
foreach ($f in $all) {
    $skip = $false
    foreach ($x in $excl) { if ($f.FullName.StartsWith($x, [System.StringComparison]::OrdinalIgnoreCase)) { $skip = $true; break } }
    if ($skip) { continue }
    $kept.Add($f)
}
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta tag=' + $Tag)
$rows.Add('#meta at=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta repo=' + $Repo)
$rows.Add('#meta exclude=' + $ExcludeRels)
$rows.Add('#meta files=' + $kept.Count)
$rows.Add('rel' + "`t" + 'bytes' + "`t" + 'sha256')
$linesForDigest = New-Object System.Collections.Generic.List[string]
foreach ($f in ($kept | Sort-Object FullName)) {
    $rel = $f.FullName.Substring($Repo.Length).TrimStart('\')
    $sha = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    $rows.Add($rel + "`t" + $f.Length + "`t" + $sha)
    $linesForDigest.Add($rel + '|' + $f.Length + '|' + $sha)
}
$digestText = ($linesForDigest -join "`n")
$sha256 = [System.Security.Cryptography.SHA256]::Create()
$digest = ([System.BitConverter]::ToString($sha256.ComputeHash($utf8.GetBytes($digestText))) -replace '-', '')
$rows.Add('#manifest_files=' + $kept.Count)
$rows.Add('#manifest_digest_sha256=' + $digest)
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
$out = Join-Path $OutDir ('mtree_' + $Tag + '.tsv')
[System.IO.File]::WriteAllLines($out, $rows, $utf8)
Write-Output ('FILES=' + $kept.Count)
Write-Output ('MANIFEST_DIGEST=' + $digest)
Write-Output ('WROTE=' + $out + '  bytes=' + (Get-Item -LiteralPath $out).Length)
