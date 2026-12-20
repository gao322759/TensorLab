# census2.ps1 (ASCII only) - corrected bucket split.
# Rationale: toolbox_compare.mjs:718 checks kind=="abnormal" BEFORE the numeric-compare branch at :765,
# so an abnormal case NEVER reaches c.compare. Therefore "numeric assertion" can only be normal/boundary.
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$caseDir = Join-Path $repo 'tests\toolbox_cases'
$graphics = '\b(plot|plot3|figure|bode|bodemag|nichols|nyquist|pzplot|pzmap|margin|allmargin|semilogx|semilogy|loglog|histogram|bar|barh|stairs|stem|area|errorbar|imshow|imagesc|surf|mesh|contour|contourf|spectrogram|pspectrum|subplot|anova1|anova2|kruskalwallis|boxplot|qqplot|cdfplot)\s*\('

$tot = 0; $execCmp = 0; $execEmpty = 0; $skip = 0; $abnAll = 0; $abnNoMl = 0
$nrmBnd = 0
$per = @()
foreach ($f in (Get-ChildItem $caseDir -Filter *.json -File | Sort-Object Name)) {
  $j = [IO.File]::ReadAllText($f.FullName) | ConvertFrom-Json
  $e=0;$em=0;$sk=0;$ab=0;$abn=0
  foreach ($fn in $j.functions) {
    $has = ($null -ne $fn.PSObject.Properties['matlab'])
    $isFalse = $has -and ($fn.matlab -eq $false)
    $cmpN = 0; if ($null -ne $fn.PSObject.Properties['compare']) { $cmpN = $fn.compare.Count }
    $setup = ''; if ($null -ne $fn.PSObject.Properties['setup']) { $setup = [string]$fn.setup }
    foreach ($kind in @('normal','boundary','abnormal')) {
      $arr = $null
      if ($null -ne $fn.PSObject.Properties[$kind]) { $arr = $fn.$kind }
      if ($null -eq $arr) { continue }
      foreach ($code in $arr) {
        $tot++
        $c = [string]$code
        $gfx = ($setup -imatch $graphics) -or ($c -imatch $graphics)
        if ($kind -eq 'abnormal') {
          $ab++; $abnAll++
          if ($isFalse -or $gfx) { $abn++; $abnNoMl++ }
        } else {
          $nrmBnd++
          if ($isFalse -or $gfx) { $sk++; $skip++ }
          elseif ($cmpN -gt 0) { $e++; $execCmp++ }
          else { $em++; $execEmpty++ }
        }
      }
    }
  }
  $per += ('{0,-22} execCmp={1,4} execEmpty={2,2} skip={3,3} abnAll={4,3} (abnNoMl={5,2})' -f $f.Name,$e,$em,$sk,$ab,$abn)
}
foreach ($p in $per) { Write-Output $p }
Write-Output ''
Write-Output ('TOTAL_CASES           = {0}' -f $tot)
Write-Output ('  normal+boundary     = {0}' -f $nrmBnd)
Write-Output ('  abnormal            = {0}' -f $abnAll)
Write-Output ('A. EXEC + numeric compare (normal/boundary, matlab:true, non-graphics, compare non-empty) = {0}' -f $execCmp)
Write-Output ('B. EXEC but compare empty (normal/boundary)                                        = {0}' -f $execEmpty)
Write-Output ('C. SKIP (normal/boundary, matlab:false or graphics-forced)                          = {0}' -f $skip)
Write-Output ('D. abnormal: error-only branch :718, NO numeric compare at all                      = {0}' -f $abnAll)
Write-Output ('   D1. of which no MATLAB reference (matlab:false or graphics)                        = {0}' -f $abnNoMl)
Write-Output ('   D2. of which has MATLAB reference (WARN if accepted / PASS if errored, id unchecked) = {0}' -f ($abnAll-$abnNoMl))
$sum = $execCmp + $execEmpty + $skip + $abnAll
Write-Output ('bucket sum = {0}   EQUAL_TOTAL = {1}' -f $sum, ($sum -eq $tot))
Write-Output ('denominator > 0 = {0}' -f ($tot -gt 0))
Write-Output ('NUMERIC_ASSERTION_SHARE = {0}/{1} = {2}%' -f $execCmp, $tot, [math]::Round(100.0*$execCmp/$tot,2))
Write-Output ('NUMERIC_SHARE_of_normal_boundary = {0}/{1} = {2}%' -f $execCmp, $nrmBnd, [math]::Round(100.0*$execCmp/$nrmBnd,2))
