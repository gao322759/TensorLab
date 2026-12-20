param([Parameter(Mandatory=$true)][string]$Exe,[Parameter(Mandatory=$true)][string]$Out)
# Pollution probe: does the binary carry code that was reverted out of the tree?
# Structure: 1 positive (must be ABSENT) + 1 positive CONTROL (must be PRESENT)
#            + 1 negative (must be ABSENT).  A lone ABSENT is meaningless without the control.
$b=[IO.File]::ReadAllBytes($Exe)
$ascii=[Text.Encoding]::ASCII.GetString($b)
$p1='lastwarn: too many input arguments'
$p2='warning: invalid input arguments'
$p3='ZZ_NO_SUCH_STRING_9f3a1c'
$lines=@(
 "EXE=$Exe"
 ("EXE_BYTES={0}" -f $b.Length)
 ("EXE_SHA256={0}" -f (Get-FileHash $Exe -Algorithm SHA256).Hash.ToLower())
 ("P1_POSITIVE_ABSENT_REQUIRED='{0}' => {1}" -f $p1, $ascii.Contains($p1))
 ("P2_POSITIVE_CONTROL_PRESENT_REQUIRED='{0}' => {1}" -f $p2, $ascii.Contains($p2))
 ("P3_NEGATIVE_ABSENT_REQUIRED='{0}' => {1}" -f $p3, $ascii.Contains($p3))
)
$ok = (-not $ascii.Contains($p1)) -and ($ascii.Contains($p2)) -and (-not $ascii.Contains($p3))
$lines += ("VERDICT=" + $(if($ok){'CLEAN'}else{'POLLUTED_OR_PROBE_BROKEN'}))
[IO.File]::WriteAllText($Out, (($lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))
$lines -join "`n"
exit $(if($ok){0}else{1})