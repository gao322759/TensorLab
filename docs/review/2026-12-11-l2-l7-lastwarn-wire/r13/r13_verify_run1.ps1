# r13_verify_run1.ps1 -- recompute every number in RUN1-PROBE-LINES.txt from the capture files on
# disk and print MATCH / MISMATCH per probe. This is what makes a transcribed run summary checkable:
# 12 probes x (out bytes+sha, err bytes+sha, exit already known from the driver) = 48 recomputations.
# It never edits the transcript. ASCII-only.
$transcript = Join-Path $PSScriptRoot 'RUN1-PROBE-LINES.txt'
if (-not (Test-Path $transcript)) { 'ABORT|missing_transcript'; exit 2 }
$alg = [System.Security.Cryptography.SHA256]::Create()
function HashFile([string]$p) {
    if (-not (Test-Path $p)) { return $null }
    $b = [IO.File]::ReadAllBytes($p)
    $h = $alg.ComputeHash($b)
    return @{ bytes = $b.Length; sha = ((($h | ForEach-Object { $_.ToString('x2') }) -join '').ToUpper()) }
}
$n = 0; $ok = 0; $bad = 0
foreach ($l in (Get-Content -LiteralPath $transcript)) {
    if (-not $l.StartsWith('PROBE|')) { continue }
    $n = $n + 1
    $f = $l.Split('|')
    $base = $f[1]
    $m = @{}
    for ($i = 2; $i -lt $f.Length; $i++) {
        $kv = $f[$i].Split('=')
        if ($kv.Length -eq 2) { $m[$kv[0]] = $kv[1] }
    }
    $outP = Join-Path $PSScriptRoot ($base + '_r13.out.txt')
    $errP = Join-Path $PSScriptRoot ($base + '_r13.err.txt')
    $o = HashFile $outP
    $e = HashFile $errP
    $res = @()
    if ($null -eq $o) { $res += 'OUT_ABSENT' } else {
        if (([string]$o.bytes) -eq $m['OUT_BYTES']) { $res += 'OUT_BYTES=MATCH' } else { $res += ('OUT_BYTES=MISMATCH(disk=' + $o.bytes + ')') }
        if ($o.sha -eq $m['OUT_SHA256']) { $res += 'OUT_SHA=MATCH' } else { $res += ('OUT_SHA=MISMATCH(disk=' + $o.sha + ')') }
    }
    if ($null -eq $e) { $res += 'ERR_ABSENT' } else {
        if (([string]$e.bytes) -eq $m['ERR_BYTES']) { $res += 'ERR_BYTES=MATCH' } else { $res += ('ERR_BYTES=MISMATCH(disk=' + $e.bytes + ')') }
        if ($e.sha -eq $m['ERR_SHA256']) { $res += 'ERR_SHA=MATCH' } else { $res += ('ERR_SHA=MISMATCH(disk=' + $e.sha + ')') }
    }
    $line = 'VERIFY1|' + $base + '|EXIT_TRANSCRIBED=' + $m['EXIT'] + '|' + ($res -join '|')
    $line
    if (($res -join '|') -match 'MISMATCH' -or ($res -join '|') -match 'ABSENT') { $bad = $bad + 1 } else { $ok = $ok + 1 }
}
'VERIFY1_SUMMARY|PROBES=' + $n + '|FULLY_MATCHED=' + $ok + '|NOT_MATCHED=' + $bad
'VERIFY1_DONE'
