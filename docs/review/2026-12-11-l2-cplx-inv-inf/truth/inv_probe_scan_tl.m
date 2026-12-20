% inv_probe_scan_tl.m — TL 侧现值（同 tag）
fprintf('PROBE=inv_probe_scan_tl\n');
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
fprintf('PROBE_END=inv_probe_scan_tl\n');
