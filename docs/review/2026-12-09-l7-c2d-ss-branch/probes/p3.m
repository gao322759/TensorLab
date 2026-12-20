n = 2; m = 2;
A = [1 2; 3 4];
B = [1 0; 0 1];
M = [A, B, zeros(n, m); zeros(m, n + m), eye(m); zeros(m, n + 2 * m)];
fprintf('CONCAT_OK sizeM=%s\n', mat2str(size(M)));
