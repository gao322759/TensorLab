$ErrorActionPreference = 'Stop'
$sh = [Security.Cryptography.SHA256]::Create()

function Sev($p) {
    $b = [IO.File]::ReadAllBytes($p)
    $lf = 0; $cr = 0; $bare = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($b[$i] -eq 0x0A) {
            $lf++
            if (($i -eq 0) -or ($b[$i-1] -ne 0x0D)) { $bare++ }
        } elseif ($b[$i] -eq 0x0D) {
            $cr++
        }
    }
    $h = ($sh.ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join ''
    return [pscustomobject]@{ BYTES = $b.Length; SHA = $h; LF = $lf; CR = $cr; BARE = $bare; LONE = $cr - ($lf - $bare) }
}

$dst = Join-Path (Get-Location) 'docs\review\2026-12-11-ruler-tracking-audit\ruler-backup'
New-Item -ItemType Directory -Force -Path $dst | Out-Null

$bak = Join-Path $env:TEMP 'tensorlab-pre-20261211'
$imgHead = Join-Path $env:TEMP 'image_head.json'

Copy-Item (Join-Path (Get-Location) 'tests\toolbox_cases\image.json') (Join-Path $dst 'image.json.POST') -Force
Copy-Item $imgHead (Join-Path $dst 'image.json.PRE') -Force
Copy-Item (Join-Path (Get-Location) 'tests\toolbox_cases\lang.json') (Join-Path $dst 'lang.json.POST') -Force
Copy-Item (Join-Path $bak 'lang.json.orig') (Join-Path $dst 'lang.json.PRE') -Force
Copy-Item (Join-Path (Get-Location) 'tools\analysis\parity_case_dedup.cjs') (Join-Path $dst 'parity_case_dedup.cjs.POST') -Force
Copy-Item (Join-Path $bak 'parity_case_dedup.cjs.orig') (Join-Path $dst 'parity_case_dedup.cjs.PRE') -Force

Write-Output '=== ruler-backup list (7-tuple) ==='
Get-ChildItem $dst -File | Sort-Object Name | ForEach-Object {
    $s = Sev $_.FullName
    '{0,-30} BYTES={1,7} SHA={2} LF={3} CR={4} BARE_LF={5} LONE_CR={6}' -f $_.Name, $s.BYTES, $s.SHA, $s.LF, $s.CR, $s.BARE, $s.LONE
}

Write-Output '=== sha cross-check vs source ==='
$a = Sev (Join-Path $dst 'image.json.POST'); $b = Sev (Join-Path (Get-Location) 'tests\toolbox_cases\image.json')
'image.POST == workspace : ' + ($a.SHA -eq $b.SHA)
$a = Sev (Join-Path $dst 'image.json.PRE')
'image.PRE  == pre-change: ' + ($a.SHA -eq 'E47A5B5B1F7A1C1DC19D3E3D6A7B2F738EF1B1C382BA42B466F82B6210ED364C')
'image.PRE  bytes = ' + $a.BYTES
$a = Sev (Join-Path $dst 'lang.json.POST'); $b = Sev (Join-Path (Get-Location) 'tests\toolbox_cases\lang.json')
'lang.POST  == workspace : ' + ($a.SHA -eq $b.SHA)
$a = Sev (Join-Path $dst 'lang.json.PRE')
'lang.PRE   == pre-change: ' + ($a.SHA -eq 'E7CD03D5C3CE5E3F451C59E06F6EAABD372AFC85956E51AE1FE1B8B9302CCEFE')
'lang.PRE   bytes = ' + $a.BYTES
$a = Sev (Join-Path $dst 'parity_case_dedup.cjs.POST'); $b = Sev (Join-Path (Get-Location) 'tools\analysis\parity_case_dedup.cjs')
'dedup.POST == workspace : ' + ($a.SHA -eq $b.SHA)
$a = Sev (Join-Path $dst 'parity_case_dedup.cjs.PRE')
'dedup.PRE  == pre-change: ' + ($a.SHA -eq 'BC50D240EC6C78282DC69C3ADE21AEC6EB964E233D868449C3AEFF121C110A6B')
'dedup.PRE  bytes = ' + $a.BYTES
