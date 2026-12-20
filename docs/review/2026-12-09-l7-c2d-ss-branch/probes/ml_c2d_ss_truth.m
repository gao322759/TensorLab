% c2d(ss) 真值取证（MATLAB R2026a）：2 个 ss × 3 种离散化方法，逐元素 A/B/C/D。
% 另加边界（0 状态 ss、MIMO ss）与非法参数（缺 Ts、负 Ts、Ts=0）的 MATLAB 原文。
format long g

Ts = 0.1;
S1 = ss(-1,1,1,0);                       % 单状态 SISO
S2 = ss([0 1;-2 -3],[0;1],[1 0],0);      % 2 状态 SISO（与 adversarial kalman 用例同系统）
SM = ss([-1 0;0 -2],[1 0;0 1],[1 0;0 1],[0 0;0 0]);  % 2 状态 2 入 2 出

methods = {'zoh','tustin','foh'};
names = {'S1','S2'};
syss = {S1,S2};

for si = 1:2
    for mi = 1:3
        try
            sysd = c2d(syss{si}, Ts, methods{mi});
            [Ad,Bd,Cd,Dd] = ssdata(sysd);
            fprintf('%s_%s Ts=%g sizeA=%s sizeB=%s sizeC=%s sizeD=%s\n', ...
                names{si}, upper(methods{mi}), sysd.Ts, ...
                mat2str(size(Ad)), mat2str(size(Bd)), mat2str(size(Cd)), mat2str(size(Dd)));
            fprintf('  A=%s\n', mat2str(Ad,12));
            fprintf('  B=%s\n', mat2str(Bd,12));
            fprintf('  C=%s\n', mat2str(Cd,12));
            fprintf('  D=%s\n', mat2str(Dd,12));
        catch err
            fprintf('%s_%s ERROR %s\n', names{si}, upper(methods{mi}), err.message);
        end
    end
end

% 边界 1：0 状态 ss
try
    S0 = ss([],[],[],[]);
    fprintf('EMPTY_SS created sizeA=%s\n', mat2str(size(S0.A)));
    sysd = c2d(S0, Ts);
    [Ad,Bd,Cd,Dd] = ssdata(sysd);
    fprintf('EMPTY_SS_ZOH sizeA=%s sizeB=%s sizeC=%s sizeD=%s A=%s B=%s C=%s D=%s\n', ...
        mat2str(size(Ad)), mat2str(size(Bd)), mat2str(size(Cd)), mat2str(size(Dd)), ...
        mat2str(Ad,12), mat2str(Bd,12), mat2str(Cd,12), mat2str(Dd,12));
catch err
    fprintf('EMPTY_SS ERROR %s\n', err.message);
end

% 边界 2：MIMO ss（zoh / tustin / foh 各一）
for mi = 1:3
    try
        sysd = c2d(SM, Ts, methods{mi});
        [Ad,Bd,Cd,Dd] = ssdata(sysd);
        fprintf('SM_%s sizeA=%s sizeB=%s sizeC=%s sizeD=%s\n', upper(methods{mi}), ...
            mat2str(size(Ad)), mat2str(size(Bd)), mat2str(size(Cd)), mat2str(size(Dd)));
        fprintf('  A=%s\n', mat2str(Ad,12));
        fprintf('  B=%s\n', mat2str(Bd,12));
        fprintf('  C=%s\n', mat2str(Cd,12));
        fprintf('  D=%s\n', mat2str(Dd,12));
    catch err
        fprintf('SM_%s ERROR %s\n', upper(methods{mi}), err.message);
    end
end

% 非法参数
try
    sysd = c2d(S1);
    fprintf('ILL_MISSING_TS NO_ERROR sizeA=%s\n', mat2str(size(sysd.A)));
catch err
    fprintf('ILL_MISSING_TS ERROR %s\n', err.message);
end

try
    sysd = c2d(S1, -0.1);
    fprintf('ILL_NEG_TS NO_ERROR sizeA=%s\n', mat2str(size(sysd.A)));
catch err
    fprintf('ILL_NEG_TS ERROR %s\n', err.message);
end

try
    sysd = c2d(S1, 0);
    fprintf('ILL_ZERO_TS NO_ERROR sizeA=%s\n', mat2str(size(sysd.A)));
catch err
    fprintf('ILL_ZERO_TS ERROR %s\n', err.message);
end

try
    sysd = c2d(S1, Ts, 'foo');
    fprintf('ILL_BAD_METHOD NO_ERROR\n');
catch err
    fprintf('ILL_BAD_METHOD ERROR %s\n', err.message);
end
