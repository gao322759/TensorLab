% 真 MATLAB R2026a 对照（v2）：逐段 try/catch，任何一段出错不影响其它段。
% 关键修正：MATLAB 里 tf 对象的 Denominator 是 1x1 cell，必须用 {1} 取系数向量；
% 用例 adversarial.rs:311 的 .Denominator(2) 在 MATLAB 里本身就是非法索引（见 v1 落盘的报错原文）。
format short

try
    [x,f,e] = fmincon(@(v) v(1)^2,[0;0],[1 0;-1 0],[-1;0],[],[],[],[]);
    fprintf('ML_FMINCON_INFEAS %.4f %.4f %d\n',x(1),x(2),e);
catch err
    fprintf('ML_FMINCON_INFEAS ERROR %s\n', err.message);
end

try
    Gz = c2d(tf(1,[1 2 1]),0.1,'zoh');
    d = Gz.Denominator{1};
    fprintf('ML_C2D_REPEAT_ZOH %.6f %.6f %.6f\n', d(1), d(2), d(3));
catch err
    fprintf('ML_C2D_REPEAT_ZOH ERROR %s\n', err.message);
end

try
    Gzt = c2d(tf(1,[1 2 1]),0.1,'tustin');
    d = Gzt.Denominator{1};
    fprintf('ML_C2D_REPEAT_TUSTIN %.6f %.6f %.6f\n', d(1), d(2), d(3));
catch err
    fprintf('ML_C2D_REPEAT_TUSTIN ERROR %s\n', err.message);
end

try
    Gzc = c2d(tf(1,[1 2 1]),0.1,'tustin');
    Gc = d2c(Gzc,0.1);
    dc = Gc.Denominator{1};
    Gz2 = c2d(tf(1,[1 1]),0.1,'tustin');
    G2 = d2d(Gz2,0.1,0.2,'tustin');
    d2 = G2.Denominator{1};
    fprintf('ML_D2C_D2D %.6f %.6f %.6f %.6f %.6f\n', dc(1),dc(2),dc(3), d2(1),d2(2));
catch err
    fprintf('ML_D2C_D2D ERROR %s\n', err.message);
end

try
    h1 = freqs([1],[1 1],[0 1]);
    h2 = freqs([2],[1 2],1);
    fprintf('ML_FREQS_COMBINED %.5f %.5f %.5f\n',abs(h1(1)),abs(h1(2)),abs(h2));
catch err
    fprintf('ML_FREQS_COMBINED ERROR %s\n', err.message);
end

try
    h = freqs([1],[1 1],1);
    fprintf('ML_FREQS_SCALAR1 %.5f\n',abs(h));
    h = freqs([1],[1 1],2);
    fprintf('ML_FREQS_SCALAR2 %.5f\n',abs(h));
    h = freqs([1],[1 1],[1 2]);
    fprintf('ML_FREQS_VEC12 %.5f %.5f\n',abs(h(1)),abs(h(2)));
catch err
    fprintf('ML_FREQS_SCALAR ERROR %s\n', err.message);
end

% 解析复核（不依赖工具箱）：exact ZOH 与 Tustin 两种口径的多项式
q = conv([1 -exp(-0.1)],[1 -exp(-0.1)]);
fprintf('ML_ANALYTIC_ZOH_POLY %.6f %.6f %.6f\n', q(1), q(2), q(3));
r = conv([21 -19],[21 -19])/441;
fprintf('ML_ANALYTIC_TUSTIN_POLY %.6f %.6f %.6f\n', r(1), r(2), r(3));
