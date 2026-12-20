% 登记用 MATLAB 对照：ss 输入的 d2c / d2d 原生行为（连续 ss 直接 d2c 在 MATLAB 也报错，
% 所以这里用 c2d 先造离散 ss，再看 d2c / d2d 能否吃 ss）。
format long g
S = ss(-1, 1, 1, 0);
Sd = c2d(S, 0.1);
try
    Gc = d2c(Sd, 0.1);
    [A, B, C, D] = ssdata(Gc);
    fprintf('ML_D2C_SS class=%s A=%s B=%s C=%s D=%s\n', class(Gc), mat2str(A, 12), mat2str(B, 12), mat2str(C, 12), mat2str(D, 12));
catch err
    fprintf('ML_D2C_SS ERROR %s\n', err.message);
end
try
    S2 = d2d(Sd, 0.2);
    [A2, B2, C2, D2] = ssdata(S2);
    fprintf('ML_D2D_SS class=%s A=%s B=%s C=%s D=%s\n', class(S2), mat2str(A2, 12), mat2str(B2, 12), mat2str(C2, 12), mat2str(D2, 12));
catch err
    fprintf('ML_D2D_SS ERROR %s\n', err.message);
end
try
    Gc2 = d2c(S, 0.1);
    fprintf('ML_D2C_CONTINUOUS_SS NO_ERROR\n');
catch err
    fprintf('ML_D2C_CONTINUOUS_SS ERROR %s\n', err.message);
end
