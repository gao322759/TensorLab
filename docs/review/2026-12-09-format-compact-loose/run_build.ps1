# ASCII-only launcher for build_fmt.ps1 -- avoids passing a non-ASCII repo path through
# Start-Process argument quoting (PS 5.1 mangles it, which is why the first fmt2 launch died
# before writing its start record). Every path here is derived from $PSScriptRoot at run time.
param(
    [Parameter(Mandatory=$true)][string]$Tag
)
$ErrorActionPreference = 'Stop'
$dir = $PSScriptRoot
$repo = (Resolve-Path (Join-Path $dir '..\..\..')).Path
$ev = @(
    (Join-Path $dir 'tree_clean_revert1.txt'),
    (Join-Path $dir 'verify_post.ps1'),
    (Join-Path $dir 'k13_dump_gate.ps1'),
    (Join-Path $dir 'tree_clean_check.ps1'),
    (Join-Path $dir 'tally_oldgap.ps1'),
    (Join-Path $repo '.tmp\k13\s3\runner.rs.before')
) -join ','
& (Join-Path $dir 'build_fmt.ps1') -Repo $repo -Tag $Tag -PkgArgs 'build -j 1 -p tl-cli --bin tensorlab' -EvidenceFiles $ev -MaxMinutes 40
