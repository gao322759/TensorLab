% 1) 用独立公式复算 MATLAB 'foh'，多系统对照（确认构造式与系统无关）；
% 2) 取 tf 输入 'foh' 的真值（供 L7 的 tf 分支复用同一实现）；
% 3) 取「输入本身是离散模型」的 MATLAB 原文错误。
format long g
Ts = 0.1;

S = { ss(-1,1,1,0), ...
      ss([0 1;-2 -3],[0;1],[1 0],0), ...
      ss([-1 0;0 -2],[1 0;0 1],[1 0;0 1],[0 0;0 0]), ...
      ss([-0.5 1 0;0 -1 2;0 0 -3],[1;0;1],[2 -1 0.5],0.25) };

for i = 1:numel(S)
    A = S{i}.A; B = S{i}.B; C = S{i}.C; D = S{i}.D;
    n = size(A,1); m = size(B,2);
    M = [A, B, zeros(n,m); zeros(m,n+m), eye(m); zeros(m,n+2*m)] * Ts;
    F = expm(M);
    Phi = F(1:n,1:n);
    F12 = F(1:n, n+1:n+m);
    G2  = F(1:n, n+m+1:n+2*m) / Ts;
    Ad = Phi;
    Bd = F12 + (Ad - eye(n)) * G2;
    Cd = C;
    Dd = D + C * G2;
    sysd = c2d(S{i}, Ts, 'foh');
    [Ad2,Bd2,Cd2,Dd2] = ssdata(sysd);
    fprintf('SYS%d formula_vs_ML max|dA|=%g max|dB|=%g max|dC|=%g max|dD|=%g\n', i, ...
        max(max(abs(Ad-Ad2))), max(max(abs(Bd-Bd2))), max(max(abs(Cd-Cd2))), max(max(abs(Dd-Dd2))));
end

% tf 输入 foh 真值
G1 = c2d(tf(1,[1 2 1]), Ts, 'foh');
fprintf('TF1_FOH num=%s den=%s Ts=%g\n', mat2str(G1.Numerator,12), mat2str(G1.Denominator{1},12), G1.Ts);
G2 = c2d(tf([1 0],[1 3 2]), Ts, 'foh');
fprintf('TF2_FOH num=%s den=%s Ts=%g\n', mat2str(G2.Numerator,12), mat2str(G2.Denominator{1},12), G2.Ts);
G3 = c2d(tf(1,[1 2 1]), Ts, 'zoh');
fprintf('TF1_ZOH num=%s den=%s\n', mat2str(G3.Numerator,12), mat2str(G3.Denominator{1},12));

% 离散输入（应报错）
try
    bad = c2d(c2d(ss(-1,1,1,0), 0.1), 0.1);
    fprintf('ILL_DISCRETE_INPUT NO_ERROR sizeA=%s\n', mat2str(size(bad.A)));
catch err
    fprintf('ILL_DISCRETE_INPUT ERROR %s\n', err.message);
end
try
    bad = c2d(c2d(tf(1,[1 1]), 0.1), 0.1);
    fprintf('ILL_DISCRETE_TF NO_ERROR\n');
catch err
    fprintf('ILL_DISCRETE_TF ERROR %s\n', err.message);
end
