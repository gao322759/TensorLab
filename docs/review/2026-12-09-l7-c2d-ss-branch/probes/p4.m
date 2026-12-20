n = 2; m = 2;
A = [1 2; 3 4];
B = [1 0; 0 1];
M = [A, B, zeros(n, m); zeros(m, n + m), eye(m); zeros(m, n + 2 * m)];
F = expm(M * 0.1);
fprintf('EXPM_OK sizeF=%s\n', mat2str(size(F)));
fprintf('SLICE_OK %s\n', mat2str(F(1:n, n+1:n+m), 6));
