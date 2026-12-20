fprintf('D01_SCALAR_BEGIN\n');
2
fprintf('D01_SCALAR_END\n');
fprintf('D02_ROW_BEGIN\n');
[1 2 3]
fprintf('D02_ROW_END\n');
fprintf('D03_COL_BEGIN\n');
[1;2;3]
fprintf('D03_COL_END\n');
fprintf('D04_MAT2_BEGIN\n');
[1 2; 3 4]
fprintf('D04_MAT2_END\n');
fprintf('D05_WIDE_BEGIN\n');
[1 2 3 4 5 6 7 8 9 10 11 12]
fprintf('D05_WIDE_END\n');
fprintf('D06_INT32_BEGIN\n');
int32(5)
fprintf('D06_INT32_END\n');
fprintf('D07_SINGLE_BEGIN\n');
single(1.5)
fprintf('D07_SINGLE_END\n');
fprintf('D08_COMPLEX_BEGIN\n');
1 + 2i
fprintf('D08_COMPLEX_END\n');
fprintf('D09_INF_BEGIN\n');
Inf
fprintf('D09_INF_END\n');
fprintf('D10_NAN_BEGIN\n');
NaN
fprintf('D10_NAN_END\n');
fprintf('D11_CHAR_BEGIN\n');
'hello'
fprintf('D11_CHAR_END\n');
fprintf('D12_STRING_BEGIN\n');
"hello"
fprintf('D12_STRING_END\n');
fprintf('D13_CELL_BEGIN\n');
{1, 'a'}
fprintf('D13_CELL_END\n');
fprintf('D14_DISP_BEGIN\n');
disp(2)
disp([1 2 3])
disp('hello')
fprintf('D14_DISP_END\n');
fprintf('D15_VAR_BEGIN\n');
v = 7;
v
fprintf('D15_VAR_END\n');
fprintf('D16_SUPPRESS_BEGIN\n');
5;
fprintf('D16_SUPPRESS_END\n');
