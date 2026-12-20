# census3.ps1 (ASCII only) - split SKIP 108 into two semantically opposite columns, with function names.
# Column E1 = 有意豁免 (explicit matlab:false): we CHOOSE not to compare.
# Column E2 = 工具能力不足被迫降级 (matlab:true but GRAPHICS_RE hit at toolbox_compare.mjs:398-399 -> :405).
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$caseDir = Join-Path $repo 'tests\toolbox_cases'
$graphics = '\b(plot|plot3|figure|bode|bodemag|nichols|nyquist|pzplot|pzmap|margin|allmargin|semilogx|semilogy|loglog|histogram|bar|barh|stairs|stem|area|errorbar|imshow|imagesc|surf|mesh|contour|contourf|spectrogram|pspectrum|subplot|anova1|anova2|kruskalwallis|boxplot|qqplot|cdfplot)\s*\('

$rows = @()
$tE1 = 0; $tE2 = 0; $tA1 = 0; $tA2 = 0; $tot = 0
foreach ($f in (Get-ChildItem $caseDir -Filter *.json -File | Sort-Object Name)) {
  $j = [IO.File]::ReadAllText($f.FullName) | ConvertFrom-Json
  foreach ($fn in $j.functions) {
    $has = ($null -ne $fn.PSObject.Properties['matlab'])
    $isFalse = $has -and ($fn.matlab -eq $false)
    $setup = ''; if ($null -ne $fn.PSObject.Properties['setup']) { $setup = [string]$fn.setup }
    $e1 = 0; $e2 = 0; $a1 = 0; $a2 = 0; $nAll = 0
    foreach ($kind in @('normal','boundary','abnormal')) {
      $arr = $null
      if ($null -ne $fn.PSObject.Properties[$kind]) { $arr = $fn.$kind }
      if ($null -eq $arr) { continue }
      foreach ($code in $arr) {
        $tot++; $nAll++
        $c = [string]$code
        $gfx = ($setup -imatch $graphics) -or ($c -imatch $graphics)
        if ($isFalse) {
          if ($kind -eq 'abnormal') { $a1++ } else { $e1++ }
        } elseif ($gfx) {
          if ($kind -eq 'abnormal') { $a2++ } else { $e2++ }
        }
      }
    }
    if (($e1 + $e2 + $a1 + $a2) -gt 0) {
      $rows += ('{0,-20} {1,-24} E1_skip_exempt={2,2} E2_skip_capability={3,2} A1_abn_exempt={4,2} A2_abn_capability={5,2} cases={6,2}' -f $f.Name, $fn.name, $e1, $e2, $a1, $a2, $nAll)
    }
    $tE1 += $e1; $tE2 += $e2; $tA1 += $a1; $tA2 += $a2
  }
}
foreach ($r in $rows) { Write-Output $r }
Write-Output ''
Write-Output ('E1 SKIP 有意豁免 (explicit matlab:false, normal/boundary) = {0}' -f $tE1)
Write-Output ('E2 SKIP 工具能力不足 (graphics forced, normal/boundary)    = {0}' -f $tE2)
Write-Output ('E1+E2 = {0}  (table said 108)' -f ($tE1+$tE2))
Write-Output ('A1 abnormal 无对照-有意豁免 = {0}' -f $tA1)
Write-Output ('A2 abnormal 无对照-能力不足 = {0}' -f $tA2)
Write-Output ('A1+A2 = {0}  (table said 42)' -f ($tA1+$tA2))
Write-Output ''
$execCmp = 2221; $execEmpty = 0; $skip = 108; $abn = 919
Write-Output ('IDENTITY: {0} + {1} + {2} + {3} = {4}' -f $execCmp, $execEmpty, $skip, $abn, ($execCmp+$execEmpty+$skip+$abn))
Write-Output ('IDENTITY_HOLDS = {0}   TOTAL_FROM_FILES = {1}' -f ((($execCmp+$execEmpty+$skip+$abn) -eq $tot)), $tot)
Write-Output ('EXECUTED = total - SKIP = {0} - {1} = {2}' -f $tot, $skip, ($tot - $skip))
