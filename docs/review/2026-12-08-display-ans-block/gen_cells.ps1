# Generate the per-cell probe scripts for the ans-block form study.
# One cell per file, and the echo-worthy statement MUST be the last line
# (measured rule: run mode echoes only the last statement of the script).
# ASCII only; UTF-8 without BOM.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)
$cells = [ordered]@{
  'c01_scalar'        = "2`n"
  'c02_row'           = "[1 2 3]`n"
  'c03_col'           = "[1;2;3]`n"
  'c04_mat2'          = "[1 2; 3 4]`n"
  'c05_wide'          = "[1 2 3 4 5 6 7 8 9 10 11 12]`n"
  'c06_int32'         = "int32(5)`n"
  'c07_single'        = "single(1.5)`n"
  'c08_complex'       = "1 + 2i`n"
  'c09_inf'           = "Inf`n"
  'c10_nan'           = "NaN`n"
  'c11_char'          = "'hello'`n"
  'c12_string'        = '"hello"' + "`n"
  'c13_cell'          = "{1, 'a'}`n"
  'c14_disp_scalar'   = "disp(2)`n"
  'c15_disp_row'      = "disp([1 2 3])`n"
  'c16_disp_mat2'     = "disp([1 2; 3 4])`n"
  'c17_var_scalar'    = "v = 7;`nv`n"
  'c18_mat3neg'       = "[-1.5 2 -33.25; 4.5 -5 6; 7 8.125 -9]`n"
  'c19_empty'         = "[]`n"
  'c20_logical'       = "true`n"
  'c21_div3'          = "100/3`n"
  'c22_negscalar'     = "-2.5`n"
  'c23_expform'       = "1e-5`n"
  'c24_struct'        = "s = struct('a',1,'b',2.5);`ns`n"
  'c25_stringarray'   = '["a" "bb"]' + "`n"
  'c26_cellnested'    = "{1,'a';[1 2],{3}}`n"
  'c27_long_scalar'   = "format long`npi`n"
  'c28_long_mat2'     = "format long`n[1/3 2/3; 3/7 4/7]`n"
  'c29_long_wide'     = "format long`n[1.5 2.5 3.5 4.5 5.5 6.5 7.5 8.5 9.5 10.5 11.5 12.5]`n"
  'c30_compact_scalar'= "format compact`n2`n"
  'c31_compact_mat2'  = "format compact`n[1 2; 3 4]`n"
  'c32_loose_scalar'  = "format loose`n2`n"
  'c33_mat5x2'        = "[1 2; 3 4; 5 6; 7 8; 9 10]`n"
  'c34_charrow'       = "'abc'`n"
  'c35_int32_row'     = "int32([1 2 3])`n"
  'c36_single_row'    = "single([1.5 2.5])`n"
  'c37_complex_col'   = "[1+2i; 3-4i]`n"
  'c38_logical_row'   = "[true false true]`n"
  'c39_two_expr'      = "2`n3`n"
}
foreach ($k in $cells.Keys) {
  $p = Join-Path $here ($k + '.m')
  [System.IO.File]::WriteAllText($p, [string]$cells[$k], $utf8)
  $len = (Get-Item -LiteralPath $p).Length
  Write-Output ($k + '.m' + "`t" + $len + 'B')
}
Write-Output ('cells=' + $cells.Count)
