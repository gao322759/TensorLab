fprintf('S00_START\n');
format loose
fprintf('S00_FORMAT_OK\n');
fprintf('S01_SCALAR_BEGIN\n');
2
fprintf('S01_SCALAR_END\n');
fprintf('S02_MAT2_BEGIN\n');
[1 2; 3 4]
fprintf('S02_MAT2_END\n');
fprintf('S03_COL_BEGIN\n');
[1;2;3]
fprintf('S03_COL_END\n');
fprintf('S04_TWO_EXPR_BEGIN\n');
1
2
fprintf('S04_TWO_EXPR_END\n');
