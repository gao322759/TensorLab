% 改 c2d 前需确认的运行时能力：tf 是否带 .Ts、try/catch 是否可用、混合拼接能否构造三块矩阵。
G = tf(1, [1 1]);
fprintf('TF class=%s\n', class(G));
fprintf('TF_Ts=%g\n', G.Ts);
fprintf('TF_isdt=%d\n', isdt(G));

try
    H = tf(1, [1 1], 0.1);
    fprintf('TF_DISCRETE_Ts=%g isdt=%d\n', H.Ts, isdt(H));
catch err
    fprintf('TF_DISCRETE_ERROR %s\n', err.message);
end

try
    x = 1;
catch err
    x = 2;
end
fprintf('TRYCATCH_OK x=%d\n', x);

n = 2; m = 2;
A = [1 2; 3 4]; B = [1 0; 0 1];
M = [A, B, zeros(n,m); zeros(m,n+m), eye(m); zeros(m,n+2*m)];
fprintf('CONCAT_OK sizeM=%s\n', mat2str(size(M)));

F = expm(M * 0.1);
fprintf('EXPM_OK size=%s maxabs=%g\n', mat2str(size(F)), max(max(abs(F))));
fprintf('SLICE_OK %s\n', mat2str(F(1:n, n+1:n+m), 6));

Z = zeros(n+m, n+m);
Z(1:n, 1:n) = A;
fprintf('SLICE_ASSIGN_OK %s\n', mat2str(Z,6));

I2 = eye(2);
R = [I2 - 0.05*A] \ [I2 + 0.05*A];
fprintf('BACKSLASH_OK %s\n', mat2str(R,6));
fprintf('INV_OK %s\n', mat2str(inv(I2),6));
