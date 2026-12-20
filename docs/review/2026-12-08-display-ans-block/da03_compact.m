fprintf('C00_START\n');
format compact
fprintf('C00_FORMAT_OK\n');
fprintf('C01_SCALAR_BEGIN\n');
2
fprintf('C01_SCALAR_END\n');
fprintf('C02_MAT2_BEGIN\n');
[1 2; 3 4]
fprintf('C02_MAT2_END\n');
fprintf('C03_COL_BEGIN\n');
[1;2;3]
fprintf('C03_COL_END\n');
format loose
fprintf('C99_END\n');
