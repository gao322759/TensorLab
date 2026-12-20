fprintf('L00_START\n');
format long
fprintf('L00_FORMAT_OK\n');
fprintf('L01_SCALAR_BEGIN\n');
pi
fprintf('L01_SCALAR_END\n');
fprintf('L02_MAT2_BEGIN\n');
[1/3 2/3; 3/7 4/7]
fprintf('L02_MAT2_END\n');
fprintf('L03_WIDE_BEGIN\n');
[1.5 2.5 3.5 4.5 5.5 6.5 7.5 8.5 9.5 10.5 11.5 12.5]
fprintf('L03_WIDE_END\n');
fprintf('L04_COMPLEX_BEGIN\n');
[1+2i, -3.25-4.5i]
fprintf('L04_COMPLEX_END\n');
fprintf('L05_COL_BEGIN\n');
[1/3; 2/3; 3/7]
fprintf('L05_COL_END\n');
format short
fprintf('L99_END\n');
