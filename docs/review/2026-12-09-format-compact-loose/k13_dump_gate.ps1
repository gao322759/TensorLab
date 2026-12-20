# Behavioural gate for the K13 dump patch: run ONE exe twice on ONE .m case, once with the
# K13_DUMP environment variable unset and once with it set to 1.
#
# A CLEAN binary (patch reverted) must behave identically in both runs: same stdout bytes,
# same stderr bytes, and zero occurrences of the token K13DUMP in either stream.
# Any difference, or any K13DUMP token, means the diagnostic patch is compiled into this exe and
# the exe must not be used as the FORMAT acceptance base.
#
# 2026-12-09 02:50 -- TWO RULER DEFECTS found by a negative control on the PATCHED exe
# (D0286B78), both fixed below:
#   1) stderr is NOT deterministic: every run appends a timing line "[VM <name> ms]"
#      (observed 25.0 ms vs 21.0 ms on the same script). Raw stderr sha256 would therefore
#      differ on a CLEAN binary too, i.e. the first version of this gate could never pass.
#      Both streams are now compared after stripping lines matching '^\[VM <num> ms\]$';
#      raw sha256 is still recorded for the record, the VERDICT uses the VM-stripped form.
#   2) the first case tried (s01_scalar) never exercised the dump: it calls no user function,
#      so the patched binary emitted zero K13DUMP lines and the gate could not distinguish
#      patched from clean. The case must define AND call a user function --
#      see k13_probe_calls_user_fn.m.
# ASCII only (PS 5.1 reads .ps1 as ANSI); non-ASCII paths arrive as parameters.
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag,
    [Parameter(Mandatory=$true)][string]$CaseFile,
    [string]$WorkDir = '',
    [int]$TimeoutMs = 90000
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
if (-not (Test-Path $Exe)) { throw ('exe not found: ' + $Exe) }
if (-not (Test-Path $CaseFile)) { throw ('case not found: ' + $CaseFile) }
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) { throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha) }
if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = (Resolve-Path (Join-Path $here '..\..\..')).Path }
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Get-Normalised {
    param([byte[]]$Bytes)
    $txt = [System.Text.Encoding]::UTF8.GetString($Bytes)
    $kept = New-Object System.Collections.Generic.List[string]
    foreach ($ln in ($txt -split "`n")) {
        if ($ln -match '^\[VM [0-9]+(\.[0-9]+)? ms\]\r?$') { $kept.Add('<VM_TIMING_STRIPPED>'); continue }
        $kept.Add($ln)
    }
    return ($kept -join "`n")
}

function Get-ShaOfText {
    param([string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    return ([System.BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($Text))) -replace '-', '')
}

function Invoke-One {
    param([string]$Suffix, [string]$EnvValue)
    if ($null -eq $EnvValue) { Remove-Item Env:\K13_DUMP -ErrorAction SilentlyContinue } else { $env:K13_DUMP = $EnvValue }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = 'run "' + $CaseFile + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.WorkingDirectory = $WorkDir
    $p = [System.Diagnostics.Process]::Start($psi)
    $oMs = New-Object System.IO.MemoryStream
    $eMs = New-Object System.IO.MemoryStream
    $ot = $p.StandardOutput.BaseStream.CopyToAsync($oMs)
    $et = $p.StandardError.BaseStream.CopyToAsync($eMs)
    $done = $p.WaitForExit($TimeoutMs)
    if (-not $done) { try { $p.Kill() } catch { } }
    [System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
    $ob = $oMs.ToArray()
    $eb = $eMs.ToArray()
    $of = Join-Path $here ('K13GATE_' + $Tag + '_' + $Suffix + '.stdout.bin')
    $ef = Join-Path $here ('K13GATE_' + $Tag + '_' + $Suffix + '.stderr.bin')
    [System.IO.File]::WriteAllBytes($of, $ob)
    [System.IO.File]::WriteAllBytes($ef, $eb)
    $txt = [System.Text.Encoding]::UTF8.GetString($eb)
    $hits = ([regex]::Matches($txt, 'K13DUMP')).Count
    $hits += ([regex]::Matches([System.Text.Encoding]::UTF8.GetString($ob), 'K13DUMP')).Count
    return [pscustomobject]@{
        Suffix   = $Suffix
        TimedOut = (-not $done)
        Exit     = $p.ExitCode
        OutBytes = $ob.Length
        ErrBytes = $eb.Length
        OutRaw   = (Get-FileHash -LiteralPath $of -Algorithm SHA256).Hash
        ErrRaw   = (Get-FileHash -LiteralPath $ef -Algorithm SHA256).Hash
        OutNorm  = (Get-ShaOfText (Get-Normalised $ob))
        ErrNorm  = (Get-ShaOfText (Get-Normalised $eb))
        DumpTokens = $hits
    }
}

$off = Invoke-One -Suffix 'off' -EnvValue $null
$on = Invoke-One -Suffix 'on' -EnvValue '1'
Remove-Item Env:\K13_DUMP -ErrorAction SilentlyContinue

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta checked_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta exe=' + $Exe)
$rows.Add('#meta exe_sha256=' + $exeSha)
$rows.Add('#meta exe_bytes=' + (Get-Item -LiteralPath $Exe).Length)
$rows.Add('#meta exe_mtime=' + (Get-Item -LiteralPath $Exe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta case=' + $CaseFile)
$rows.Add('#meta note=stderr carries a nondeterministic "[VM <name> ms]" line; VERDICT uses VM-stripped sha256, raw sha256 kept for the record')
$rows.Add('run' + "`t" + 'k13_dump_env' + "`t" + 'exit' + "`t" + 'out_bytes' + "`t" + 'err_bytes' + "`t" + 'out_sha_raw' + "`t" + 'err_sha_raw' + "`t" + 'out_sha_novm' + "`t" + 'err_sha_novm' + "`t" + 'K13DUMP_tokens' + "`t" + 'timed_out')
$rows.Add('off' + "`t" + '<unset>' + "`t" + $off.Exit + "`t" + $off.OutBytes + "`t" + $off.ErrBytes + "`t" + $off.OutRaw + "`t" + $off.ErrRaw + "`t" + $off.OutNorm + "`t" + $off.ErrNorm + "`t" + $off.DumpTokens + "`t" + $off.TimedOut)
$rows.Add('on' + "`t" + '1' + "`t" + $on.Exit + "`t" + $on.OutBytes + "`t" + $on.ErrBytes + "`t" + $on.OutRaw + "`t" + $on.ErrRaw + "`t" + $on.OutNorm + "`t" + $on.ErrNorm + "`t" + $on.DumpTokens + "`t" + $on.TimedOut)

$sameOut = ($off.OutNorm -eq $on.OutNorm)
$sameErr = ($off.ErrNorm -eq $on.ErrNorm)
$zeroTokens = (($off.DumpTokens + $on.DumpTokens) -eq 0)
$rows.Add('ASSERT stdout_novm_identical=' + $sameOut)
$rows.Add('ASSERT stderr_novm_identical=' + $sameErr)
$rows.Add('ASSERT K13DUMP_tokens_total=' + ($off.DumpTokens + $on.DumpTokens))
if ($sameOut -and $sameErr -and $zeroTokens) { $rows.Add('VERDICT=CLEAN_NO_DUMP_PATH') } else { $rows.Add('VERDICT=DUMP_PATCH_PRESENT') }

$out = Join-Path $here ('k13dump_gate_' + $Tag + '.tsv')
[System.IO.File]::WriteAllLines($out, $rows, $utf8)
$rows | ForEach-Object { $_ }
Write-Output ('WROTE=' + $out)
