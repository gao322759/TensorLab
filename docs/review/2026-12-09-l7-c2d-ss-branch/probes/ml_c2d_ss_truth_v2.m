% c2d(ss) 真值取证 v2（MATLAB R2026a）：3 个 ss × 3 种方法，逐元素 A/B/C/D。
% 另加边界（0 状态 ss、MIMO ss）与非法参数（缺 Ts、负 Ts、Ts=0、离散输入）原文。
% 只打印，不做断言。
format long g
Ts = 0.1;

S1 = ss(-1, 1, 1, 0);                                                % n=1, SISO
S2 = ss([0 1; -2 -3], [0; 1], [1 0], 0);                             % n=2, SISO
S3 = ss([-0.5 1 0; 0 -1 2; 0 0 -3], [1; 0; 1], [2 -1 0.5], 0.25);    % n=3, D~=0
SM = ss([-1 0; 0 -2], [1 0; 0 1], [1 0; 0 1], [0 0; 0 0]);           % n=2, 2x2 MIMO

mets = {'zoh', 'tustin', 'foh'};
names = {'S1', 'S2', 'S3'};
syss = {S1, S2, S3};

for si = 1:3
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

S0 = ss([], [], [], []);
fprintf('EMPTY_SS created sizeA=%s\n', mat2str(size(S0.A)));
sysd = c2d(S0, Ts);
[Ad, Bd, Cd, Dd] = ssdata(sysd);
fprintf('EMPTY_SS_ZOH sizeA=%s sizeB=%s sizeC=%s sizeD=%s A=%s B=%s C=%s D=%s\n', ...
    mat2str(size(Ad)), mat2str(size(Bd)), mat2str(size(Cd)), mat2str(size(Dd)), ...
    mat2str(Ad, 12), mat2str(Bd, 12), mat2str(Cd, 12), mat2str(Dd, 12));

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

G1 = c2d(tf(1, [1 2 1]), Ts, 'foh');
fprintf('TF1_FOH num=%s den=%s Ts=%g\n', mat2str(G1.Numerator{1}, 12), mat2str(G1.Denominator{1}, 12), G1.Ts);
G2 = c2d(tf([1 0], [1 3 2]), Ts, 'foh');
fprintf('TF2_FOH num=%s den=%s Ts=%g\n', mat2str(G2.Numerator{1}, 12), mat2str(G2.Denominator{1}, 12), G2.Ts);

try
    sysd = c2d(S1);
    fprintf('ILL_MISSING_TS NO_ERROR\n');
catch err
    fprintf('ILL_MISSING_TS ERROR %s\n', err.message);
end
try
    sysd = c2d(S1, -0.1);
    fprintf('ILL_NEG_TS NO_ERROR\n');
catch err
    fprintf('ILL_NEG_TS ERROR %s\n', err.message);
end
try
    sysd = c2d(S1, 0);
    fprintf('ILL_ZERO_TS NO_ERROR\n');
catch err
    fprintf('ILL_ZERO_TS ERROR %s\n', err.message);
end
try
    sysd = c2d(c2d(S1, 0.1), 0.1);
    fprintf('ILL_DISCRETE_INPUT NO_ERROR\n');
catch err
    fprintf('ILL_DISCRETE_INPUT ERROR %s\n', err.message);
end
