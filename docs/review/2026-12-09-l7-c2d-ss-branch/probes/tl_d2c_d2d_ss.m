% 登记用：d2c / d2d 是否同样缺 ss 分支（本单只登记不修）。与 ml_d2c_d2d_ss.m 同口径。
S = ss(-1, 1, 1, 0);
Sd = c2d(S, 0.1);
try
    Gc = d2c(Sd, 0.1);
    fprintf('TL_D2C_SS OK class=%s\n', class(Gc));
catch err
    fprintf('TL_D2C_SS ERROR %s\n', err.message);
end
try
    S2 = d2d(Sd, 0.2);
    fprintf('TL_D2D_SS OK class=%s\n', class(S2));
catch err
    fprintf('TL_D2D_SS ERROR %s\n', err.message);
end
try
    Gc2 = d2c(S, 0.1);
    fprintf('TL_D2C_CONTINUOUS_SS NO_ERROR\n');
catch err
    fprintf('TL_D2C_CONTINUOUS_SS ERROR %s\n', err.message);
end
try
    G = tf(1, [1 1]);
    Gz = c2d(G, 0.1);
    G2 = d2d(Gz, 0.2);
    fprintf('TL_D2D_TF OK den=%s\n', mat2str(G2.Denominator, 6));
catch err
    fprintf('TL_D2D_TF ERROR %s\n', err.message);
end
