# 生成 TL-L3-CELL-NEWLINE-SEPARATOR 的取证用例（精确控制行尾：LF / CRLF）
# 用法：powershell -NoProfile -ExecutionPolicy Bypass -File make_cases.ps1
# 产物：本目录下 <case>.m + cases_index.tsv
$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$utf8 = New-Object System.Text.UTF8Encoding($false)
$LF = "`n"
$CRLF = "`r`n"

$cases = @(
  @{ n='m01_nl_lf';          eol=$LF;   lines=@('x = [1 2','3 4]; disp(size(x))') },
  @{ n='m01_nl_crlf';        eol=$CRLF; lines=@('x = [1 2','3 4]; disp(size(x))') },
  @{ n='m02_semi_lf';        eol=$LF;   lines=@('x = [1 2; 3 4]; disp(size(x))') },
  @{ n='m02_semi_crlf';      eol=$CRLF; lines=@('x = [1 2; 3 4]; disp(size(x))') },
  @{ n='m03_mix_lf';         eol=$LF;   lines=@('x = [1 2','3 4; 5 6]; disp(size(x))') },
  @{ n='m04_blank_lf';       eol=$LF;   lines=@('x = [1 2','','3 4]; disp(size(x))') },
  @{ n='m05_multispace_lf';  eol=$LF;   lines=@('x = [1    2','3    4]; disp(size(x))') },
  @{ n='m06_tab_lf';         eol=$LF;   lines=@("x = [1`t2","3`t4]; disp(size(x))") },
  @{ n='c01_comma_lf';       eol=$LF;   lines=@('p = {1,2','3,4}; disp(size(p))') },
  @{ n='c01_comma_crlf';     eol=$CRLF; lines=@('p = {1,2','3,4}; disp(size(p))') },
  @{ n='c02_space_lf';       eol=$LF;   lines=@('p = {1 2','3 4}; disp(size(p))') },
  @{ n='c02_space_crlf';     eol=$CRLF; lines=@('p = {1 2','3 4}; disp(size(p))') },
  @{ n='c03_str_lf';         eol=$LF;   lines=@("p = {'ab','cd'","'ef','gh'}; disp(size(p))") },
  @{ n='c03_str_crlf';       eol=$CRLF; lines=@("p = {'ab','cd'","'ef','gh'}; disp(size(p))") },
  @{ n='f01_arg_lf';         eol=$LF;   lines=@('disp(max(1,','2))') },
  @{ n='f01_arg_crlf';       eol=$CRLF; lines=@('disp(max(1,','2))') },
  @{ n='f02_mat_in_call_lf'; eol=$LF;   lines=@('disp(size([1 2','3 4]))') },
  @{ n='f02_mat_in_call_crlf';eol=$CRLF;lines=@('disp(size([1 2','3 4]))') },
  @{ n='n01_comment_then_nl_lf'; eol=$LF; lines=@('x = 1; % note','y = 2; disp(x+y)') },
  @{ n='n02_comment_in_matrix_lf'; eol=$LF; lines=@('x = [1 2 % row1','3 4]; disp(size(x))') },
  @{ n='k01_cont_matrix_lf'; eol=$LF;   lines=@('x = [1 2 ...','3 4]; disp(size(x))') },
  @{ n='k02_cont_expr_lf';   eol=$LF;   lines=@('y = 1 + ...','2; disp(y)') },
  @{ n='i01_index_lf';       eol=$LF;   lines=@('a = [1 2','3 4]; disp(a(2,1))') },
  @{ n='i01_index_crlf';     eol=$CRLF; lines=@('a = [1 2','3 4]; disp(a(2,1))') }
)

$idx = New-Object System.Collections.Generic.List[string]
$idx.Add("case`tfile`teol`tbytes")
foreach ($c in $cases) {
  $text = ($c.lines -join $c.eol)
  if ($text.Length -gt 0) { $text = $text + $c.eol }   # 末行也带换行
  $path = Join-Path $dir ($c.n + '.m')
  [System.IO.File]::WriteAllText($path, $text, $utf8)
  $b = [System.IO.File]::ReadAllBytes($path)
  $eolName = if ($c.eol -eq $CRLF) { 'CRLF' } else { 'LF' }
  $idx.Add(($c.n + "`t" + ($c.n + '.m') + "`t" + $eolName + "`t" + $b.Length))
}
[System.IO.File]::WriteAllLines((Join-Path $dir 'cases_index.tsv'), $idx, $utf8)
"created=$($cases.Count) dir=$dir"
