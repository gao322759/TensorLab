# r13_ledger.ps1 -- seven-element ledger (bytes / sha256 / LF / CR / BARE_LF / LONE_CR / BOM / mtime)
# for every artifact this supplement produced. Assertion: LONE_CR = CR - (LF - BARE_LF) must be 0.
# ASCII-only script. Paths are passed relative to $PSScriptRoot via -List (comma separated).
param([string[]]$List)
if (-not $List -or $List.Count -eq 0) {
    $List = @(
      'r13_run_extra.ps1','r13_run_ml.ps1','r13_derive.ps1','r13_derive2.ps1','r13_msgsrc.ps1',
      'r13_fprintf_empty.m','r13_fprintf_empty2.m',
      'r13_fprintf_empty_r13b.out.txt','r13_fprintf_empty_r13b.err.txt',
      'r13_fprintf_empty2_r13b.out.txt','r13_fprintf_empty2_r13b.err.txt',
      'tl_crossrun_A2_r13b.out.txt','tl_crossrun_A2_r13b.err.txt',
      'tl_crossrun_B2_r13b.out.txt','tl_crossrun_B2_r13b.err.txt',
      'tl_crossrun_C1_r13b.out.txt','tl_crossrun_C1_r13b.err.txt',
      'tl_crossrun_C2b_r13b.out.txt','tl_crossrun_C2b_r13b.err.txt',
      'report-warnings-derived-r13.txt','report-warnings-derived-r13b.txt'
    )
}
# -File hands the list over as literal strings, so a comma separated single argument arrives
# unsplit. Explode it here (this is also why the earlier call printed ABSENT once).
$flat = @()
foreach ($item in $List) { foreach ($piece in ($item -split ',')) { if ($piece.Trim() -ne '') { $flat += $piece.Trim() } } }
$List = $flat

function Get-Ledger([string]$path) {
    $b = [IO.File]::ReadAllBytes($path)
    $lf = 0; $cr = 0; $crlf = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($b[$i] -eq 10) { $lf = $lf + 1 }
        if ($b[$i] -eq 13) {
            $cr = $cr + 1
            if (($i + 1) -lt $b.Length -and $b[$i + 1] -eq 10) { $crlf = $crlf + 1 }
        }
    }
    $bare = $lf - $crlf
    $lone = $cr - $crlf
    $bom = 'NONE'
    if ($b.Length -ge 3 -and $b[0] -eq 239 -and $b[1] -eq 187 -and $b[2] -eq 191) { $bom = 'UTF8' }
    $alg = [System.Security.Cryptography.SHA256]::Create()
    $h = $alg.ComputeHash($b)
    $hex = (($h | ForEach-Object { $_.ToString('x2') }) -join '').ToUpper()
    $it = Get-Item -LiteralPath $path
    $line = 'LEDGER|' + $path.Replace($PSScriptRoot + '\', '') + '|BYTES=' + $b.Length + '|SHA256=' + $hex +
            '|LF=' + $lf + '|CR=' + $cr + '|BARE_LF=' + $bare + '|LONE_CR=' + $lone + '|BOM=' + $bom +
            '|MTIME=' + $it.LastWriteTime.ToString('yyyy-MM-ddTHH:mm:ss.fffffff')
    return $line
}
foreach ($rel in $List) {
    $p = Join-Path $PSScriptRoot $rel
    if (-not (Test-Path $p)) { 'LEDGER|' + $rel + '|ABSENT'; continue }
    $l = Get-Ledger $p
    if ($l -match '\|LONE_CR=0\|') { $l + '|ASSERT_LONE_CR=OK' } else { $l + '|ASSERT_LONE_CR=FAIL' }
}
'LEDGER_DONE'
