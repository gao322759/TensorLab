% 真 MATLAB R2026a 对照（v3）：ss 类属性 + c2d(ss) + freqs 标量第二参数的语义。
format short

try
    s = ss(-1,1,1,0);
    fprintf('ML2_SS_CLASS %s\n', class(s));
catch err
    fprintf('ML2_SS_CLASS ERROR %s\n', err.message);
end

try
    s = ss(-1,1,1,0);
    v = s.Numerator;
    fprintf('ML2_SS_NUMERATOR ok numel=%d value=%s\n', numel(v), mat2str(v));
catch err
    fprintf('ML2_SS_NUMERATOR ERROR %s\n', err.message);
end

try
    s = ss(-1,1,1,0);
    v = s.Denominator;
    fprintf('ML2_SS_DENOMINATOR ok numel=%d value=%s\n', numel(v), mat2str(v));
catch err
    fprintf('ML2_SS_DENOMINATOR ERROR %s\n', err.message);
end

try
    s = ss(-1,1,1,0);
    sysd = c2d(s,0.1);
    [Ad,Bd,Cd,Dd] = ssdata(sysd);
    fprintf('ML2_C2D_SS %.10g %.10g %.10g %.10g\n', Ad(1,1), Bd(1), Cd(1), Dd);
catch err
    fprintf('ML2_C2D_SS ERROR %s\n', err.message);
end

try
    [h,w] = freqs([1],[1 1],1);
    fprintf('ML2_FREQS_N1 numel_h=%d numel_w=%d w=%s\n', numel(h), numel(w), mat2str(w));
    [h,w] = freqs([1],[1 1],2);
    fprintf('ML2_FREQS_N2 numel_h=%d numel_w=%d w=%s\n', numel(h), numel(w), mat2str(w));
    [h,w] = freqs([1],[1 1]);
    fprintf('ML2_FREQS_DEFAULT numel_h=%d w_first=%g w_last=%g\n', numel(h), w(1), w(end));
catch err
    fprintf('ML2_FREQS ERROR %s\n', err.message);
end
