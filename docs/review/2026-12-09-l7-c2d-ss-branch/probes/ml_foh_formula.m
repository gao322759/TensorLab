% 反推 MATLAB 'foh' 的构造式：把三块矩阵指数各分块打印出来，和 c2d(...,'foh') 的
% 官方输出逐项对齐，确定 Bd/Dd 到底取哪几块的哪种组合。只打印，不下断言。
format long g
Ts = 0.1;

cases = { ...
    'S1', ss(-1,1,1,0); ...
    'S2', ss([0 1;-2 -3],[0;1],[1 0],0) };

for ci = 1:2
    nm = cases{ci,1}; S = cases{ci,2};
    A = S.A; B = S.B; C = S.C; D = S.D;
    n = size(A,1); m = size(B,2);
    M = [A, B, zeros(n,m); zeros(m,n+m), eye(m); zeros(m,n+2*m)] * Ts;
    F = expm(M);
    Phi  = F(1:n, 1:n);
    F12  = F(1:n, n+1:n+m);
    F13  = F(1:n, n+m+1:n+2*m);

    sysd = c2d(S, Ts, 'foh');
    [Ad,Bd,Cd,Dd] = ssdata(sysd);

    fprintf('%s Phi_is_Ad = %d  (max|Phi-Ad|=%g)\n', nm, isequal(size(Phi),size(Ad)), max(max(abs(Phi-Ad))));
    fprintf('%s F12 = %s\n', nm, mat2str(F12,12));
    fprintf('%s F13 = %s\n', nm, mat2str(F13,12));
    fprintf('%s ML_Bd = %s | ML_Dd = %s | ML_Cd = %s\n', nm, mat2str(Bd,12), mat2str(Dd,12), mat2str(Cd,12));

    cand = { ...
        'F12', F12; ...
        'F12+F13', F12+F13; ...
        'F12-F13', F12-F13; ...
        'Phi*F13', Phi*F13; ...
        'F12-Phi*F13', F12-Phi*F13; ...
        'F12+F13-Phi*F13', F12+F13-Phi*F13 };
    for k = 1:size(cand,1)
        fprintf('  cand Bd %-16s max|diff|=%g\n', cand{k,1}, max(max(abs(cand{k,2}-Bd))));
    end

    d1 = D + C*F13;
    d2 = D + C*(Phi*F13);
    d3 = D + C*(F12+F13) - C*Bd;
    fprintf('  cand Dd D+C*F13 max|diff|=%g ; D+C*Phi*F13 max|diff|=%g ; D+C*(F12+F13)-C*Bd max|diff|=%g\n', ...
        max(max(abs(d1-Dd))), max(max(abs(d2-Dd))), max(max(abs(d3-Dd))));
    fprintf('  cand Cd = C ? max|diff|=%g\n', max(max(abs(C-Cd))));
end
