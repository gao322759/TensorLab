% inv_probe_scan.m — INV-INF 真值 第 3 批：|z| 崩溃边界扫描（asin/atanh，z = R(1+i)）
% 目的：定位「主项相消」与「zero_small 归零」各自的量级起点，供前置分档阈值设计
fprintf('PROBE=inv_probe_scan\n');
fprintf('MATLAB_VERSION=%s\n', version);
Rs = [1e6 1e7 1e8 1e9 1e10 1e12];
for k = 1:numel(Rs)
    R = Rs(k);
    x = complex(R,R);  y = asin(x);
    fprintf('A_R%g fn=asin re=%.17g im=%.17g isreal=%d\n', R, real(y), imag(y), isreal(y));
end
for k = 1:numel(Rs)
    R = Rs(k);
    x = complex(R,R);  y = atanh(x);
    fprintf('T_R%g fn=atanh re=%.17g im=%.17g isreal=%d\n', R, real(y), imag(y), isreal(y));
end
fprintf('PROBE_END=inv_probe_scan\n');
