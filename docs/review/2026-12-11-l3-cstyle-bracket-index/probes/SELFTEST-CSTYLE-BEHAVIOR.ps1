param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [string]$Scratch='F:\tl_tmp\cstyle-behavior',
    [int]$TimeoutMs = 90000
)
# Behavioural self-check for TL-L3-CSTYLE-BRACKET-INDEX. Runs 4 cells on a given exe.
# Pre-build the OLD exe must FAIL cases 1 and 3 (they are still accepted); the new exe
# must PASS all four. A checker that also passes on the old exe would prove nothing.
$enc = New-Object Text.UTF8Encoding($false)
if(-not (Test-Path $Exe)){ "ERROR: exe not found: $Exe"; exit 2 }
if(Test-Path $Scratch){ Remove-Item $Scratch -Recurse -Force }
New-Item -ItemType Directory -Path $Scratch -Force | Out-Null
$cases = @{
  'c1_reject_adjacent'      = "try`n  y = {1[2]};`n  disp(y);`ncatch e`n  fprintf('ERRID=%s\n', e.identifier);`n  rethrow(e);`nend`n"
  'c2_keep_space_separated' = "try`n  y = {1 [2]};`n  fprintf('NUMEL=%d\n', numel(y));`ncatch e`n  fprintf('ERRID=%s\n', e.identifier);`n  rethrow(e);`nend`n"
  'c3_reject_plain_index'   = "try`n  x = [1 2];`n  y = x[2];`n  disp(y);`ncatch e`n  fprintf('ERRID=%s\n', e.identifier);`n  rethrow(e);`nend`n"
  'c4_control_err_runtime'  = "try`n  x = [1 2];`n  y = x(false);`n  disp(y);`ncatch e`n  fprintf('ERRID=%s\n', e.identifier);`n  rethrow(e);`nend`n"
}
$res = @{}
foreach($k in $cases.Keys){
    $f = Join-Path $Scratch ($k + '.m')
    [IO.File]::WriteAllText($f, $cases[$k], $enc)
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = "run `"$f`" -TimeoutMs $TimeoutMs"
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError  = $true
    $psi.UseShellExecute = $false
    $psi.StandardOutputEncoding = New-Object Text.UTF8Encoding($false)
    $psi.StandardErrorEncoding  = New-Object Text.UTF8Encoding($false)
    $p = [Diagnostics.Process]::Start($psi)
    $so = $p.StandardOutput.ReadToEnd()
    $se = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    $res[$k] = @{
        exit  = $p.ExitCode
        errid = ($so -match 'ERRID=')
        out   = ($so.Trim() -replace "`r?`n", ' | ')
        err1  = (($se.Trim() -split "`r?`n")[0])
    }
}
$fail = 0
function Check($name, $cond, $detail){
    if($cond){ "PASS  $name" } else { $script:fail++; "FAIL  $name  $detail" }
}
$c1 = $res['c1_reject_adjacent'];  Check 'c1 {1[2]} must be REJECTED at parse time (exit!=0, no ERRID)' (($c1.exit -ne 0) -and (-not $c1.errid)) "exit=$($c1.exit) errid=$($c1.errid) out=[$($c1.out)]"
$c2 = $res['c2_keep_space_separated']; Check 'c2 {1 [2]} must BE LEGAL 1x2 cell (old exe wrongly rejects it: TL_TOO_STRICT)' (($c2.exit -eq 0) -and (-not $c2.errid) -and ($c2.out -match 'NUMEL=2')) "exit=$($c2.exit) errid=$($c2.errid) out=[$($c2.out)]"
$c3 = $res['c3_reject_plain_index']; Check 'c3 x[2] must be REJECTED at parse time (exit!=0, no ERRID)' (($c3.exit -ne 0) -and (-not $c3.errid)) "exit=$($c3.exit) errid=$($c3.errid) out=[$($c3.out)]"
$c4 = $res['c4_control_err_runtime']; Check 'c4 positive control: a runtime error MUST still print ERRID (probe alive)' ($c4.errid -eq $true) "exit=$($c4.exit) errid=$($c4.errid) out=[$($c4.out)]"
"----"
"EXE=$Exe"
"CTRL_HITS=$([int]($c4.errid))"
if($fail -eq 0){ "SELFTEST=PASS  cells=4  failures=0"; exit 0 } else { "SELFTEST=FAIL  cells=4  failures=$fail"; exit 1 }