n = 2; m = 2;
A = [1 2; 3 4];
B = [1 0; 0 1];
R1 = [A, B, zeros(n, m)];
fprintf('R1_OK size=%s\n', mat2str(size(R1)));
R2 = [zeros(m, n + m), eye(m)];
fprintf('R2_OK size=%s\n', mat2str(size(R2)));
R3 = [A, B; zeros(m, n + m), eye(m)];
fprintf('R3_OK size=%s\n', mat2str(size(R3)));
