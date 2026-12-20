% 探测 runmat 内建 ss 类的对象模型（改 c2d 前必须先确认能构造带 Ts 的 ss、能取 A/B/C/D）。
s = ss(-1,1,1,0);
fprintf('class=%s\n', class(s));
try
    fprintf('A='); disp(s.A);
    fprintf('B='); disp(s.B);
    fprintf('C='); disp(s.C);
    fprintf('D='); disp(s.D);
catch err
    fprintf('READ_ABCD_ERROR %s\n', err.message);
end
try
    fprintf('Ts=%g\n', s.Ts);
catch err
    fprintf('READ_TS_ERROR %s\n', err.message);
end
try
    s2 = ss(-1,1,1,0,0.1);
    fprintf('FIVE_ARG_OK class=%s Ts=%g\n', class(s2), s2.Ts);
catch err
    fprintf('FIVE_ARG_ERROR %s\n', err.message);
end
try
    e = ss([],[],[],[]);
    fprintf('EMPTY_OK class=%s sizeA=%s sizeB=%s\n', class(e), mat2str(size(e.A)), mat2str(size(e.B)));
catch err
    fprintf('EMPTY_ERROR %s\n', err.message);
end
try
    M = eye(2);
    fprintf('EYE_OK %s\n', mat2str(M));
    X = [1 2;3 5] \ [1;2];
    fprintf('MDIVIDE_OK %s\n', mat2str(X,6));
catch err
    fprintf('EYE_OR_MDIVIDE_ERROR %s\n', err.message);
end
try
    fprintf('ISDT(s)=%d\n', isdt(s));
catch err
    fprintf('ISDT_ERROR %s\n', err.message);
end
