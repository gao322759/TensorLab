% TL 侧对照：与 ml_c2d_ss_truth.m 逐行同格式，便于直接 diff。
format long

Ts = 0.1;
S1 = ss(-1, 1, 1, 0);
S2 = ss([0 1; -2 -3], [0; 1], [1 0], 0);
SM = ss([-1 0; 0 -2], [1 0; 0 1], [1 0; 0 1], [0 0; 0 0]);

mets = {'zoh', 'tustin', 'foh'};
names = {'S1', 'S2'};
syss = {S1, S2};

for si = 1:2
    for mi = 1:3
        sysd = c2d(syss{si}, Ts, mets{mi});
        [Ad, Bd, Cd, Dd] = ssdata(sysd);
        fprintf('%s_%s Ts=%g sizeA=%s sizeB=%s sizeC=%s sizeD=%s\n', ...
            names{si}, upper(mets{mi}), sysd.Ts, ...
            mat2str(size(Ad)), mat2str(size(Bd)), mat2str(size(Cd)), mat2str(size(Dd)));
        fprintf('  A=%s\n', mat2str(Ad, 12));
        fprintf('  B=%s\n', mat2str(Bd, 12));
        fprintf('  C=%s\n', mat2str(Cd, 12));
        fprintf('  D=%s\n', mat2str(Dd, 12));
    end
end

% 边界 1：0 状态 ss
S0 = ss([], [], [], []);
fprintf('EMPTY_SS created sizeA=%s\n', mat2str(size(S0.A)));
sysd = c2d(S0, Ts);
[Ad, Bd, Cd, Dd] = ssdata(sysd);
fprintf('EMPTY_SS_ZOH sizeA=%s sizeB=%s sizeC=%s sizeD=%s A=%s B=%s C=%s D=%s\n', ...
    mat2str(size(Ad)), mat2str(size(Bd)), mat2str(size(Cd)), mat2str(size(Dd)), ...
    mat2str(Ad, 12), mat2str(Bd, 12), mat2str(Cd, 12), mat2str(Dd, 12));

% 边界 2：MIMO ss
for mi = 1:3
    sysd = c2d(SM, Ts, mets{mi});
    [Ad, Bd, Cd, Dd] = ssdata(sysd);
    fprintf('SM_%s sizeA=%s sizeB=%s sizeC=%s sizeD=%s\n', upper(mets{mi}), ...
        mat2str(size(Ad)), mat2str(size(Bd)), mat2str(size(Cd)), mat2str(size(Dd)));
    fprintf('  A=%s\n', mat2str(Ad, 12));
    fprintf('  B=%s\n', mat2str(Bd, 12));
    fprintf('  C=%s\n', mat2str(Cd, 12));
    fprintf('  D=%s\n', mat2str(Dd, 12));
end

% tf 输入 'foh'
G1 = c2d(tf(1, [1 2 1]), Ts, 'foh');
fprintf('TF1_FOH num=%s den=%s Ts=%g\n', mat2str(G1.Numerator, 12), mat2str(G1.Denominator, 12), G1.Ts);
G2 = c2d(tf([1 0], [1 3 2]), Ts, 'foh');
fprintf('TF2_FOH num=%s den=%s Ts=%g\n', mat2str(G2.Numerator, 12), mat2str(G2.Denominator, 12), G2.Ts);
