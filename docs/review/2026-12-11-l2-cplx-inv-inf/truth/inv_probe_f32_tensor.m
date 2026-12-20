% inv_probe_f32_tensor.m — INV-INF 真值取件 · 第 2/3 组：single(f32) 复数 + 多元素复数张量
% 口径：每格 tag + class + re/im（%.17g，single 先 double 化）+ 1/re（判 ±0）
fprintf('PROBE=inv_probe_f32_tensor\n');
fprintf('MATLAB_VERSION=%s\n', version);

x1 = complex(single(0), single(Inf));   y1 = asin(x1);
fprintf('S1 fn=asin xcls=%s ycls=%s re=%.17g im=%.17g invre=%.17g\n', class(x1), class(y1), double(real(y1)), double(imag(y1)), 1/double(real(y1)));

x2 = complex(single(0), single(Inf));   y2 = atanh(x2);
fprintf('S2 fn=atanh xcls=%s ycls=%s re=%.17g im=%.17g invre=%.17g\n', class(x2), class(y2), double(real(y2)), double(imag(y2)), 1/double(real(y2)));

x3 = complex(single(0), single(1e16));  y3 = asin(x3);
fprintf('S3 fn=asin xcls=%s ycls=%s re=%.17g im=%.17g invre=%.17g\n', class(x3), class(y3), double(real(y3)), double(imag(y3)), 1/double(real(y3)));

x4 = complex(single(0), single(1e16));  y4 = atanh(x4);
fprintf('S4 fn=atanh xcls=%s ycls=%s re=%.17g im=%.17g invre=%.17g\n', class(x4), class(y4), double(real(y4)), double(imag(y4)), 1/double(real(y4)));

v1 = [complex(0,Inf) complex(0,-Inf)];  w1 = asin(v1);
fprintf('T1 fn=asin numel=%d sz=%dx%d cls=%s\n', numel(v1), size(v1,1), size(v1,2), class(w1));
for j = 1:numel(w1)
    fprintf('T1_e%d re=%.17g im=%.17g invre=%.17g\n', j, real(w1(j)), imag(w1(j)), 1/real(w1(j)));
end

v2 = [complex(0,Inf) complex(0,-Inf)];  w2 = atanh(v2);
fprintf('T2 fn=atanh numel=%d sz=%dx%d cls=%s\n', numel(v2), size(v2,1), size(v2,2), class(w2));
for j = 1:numel(w2)
    fprintf('T2_e%d re=%.17g im=%.17g invre=%.17g\n', j, real(w2(j)), imag(w2(j)), 1/real(w2(j)));
end

fprintf('PROBE_END=inv_probe_f32_tensor\n');
