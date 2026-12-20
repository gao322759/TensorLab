% inv_probe_f32_k4f5.m — INV-INF 真值 第 4 批：f32（single）与张量上的 K4 / F5
fprintf('PROBE=inv_probe_f32_k4f5\n');
fprintf('MATLAB_VERSION=%s\n', version);

% --- single: F5（双 Inf）---
x = complex(single(Inf),single(Inf));   y = asin(x);
fprintf('SF5a fn=asin xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), double(real(y)), double(imag(y)));
x = complex(single(Inf),single(Inf));   y = atanh(x);
fprintf('SF5b fn=atanh xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), double(real(y)), double(imag(y)));
x = complex(single(Inf),single(-Inf));  y = asin(x);
fprintf('SF5c fn=asin xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), double(real(y)), double(imag(y)));
x = complex(single(Inf),single(-Inf));  y = atanh(x);
fprintf('SF5d fn=atanh xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), double(real(y)), double(imag(y)));

% --- single: K4（大有限非轴向）---
x = complex(single(1e3),single(1e3));   y = asin(x);
fprintf('SK4a fn=asin R=1e3 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), double(real(y)), double(imag(y)));
x = complex(single(1e4),single(1e4));   y = asin(x);
fprintf('SK4b fn=asin R=1e4 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), double(real(y)), double(imag(y)));
x = complex(single(1e6),single(1e6));   y = asin(x);
fprintf('SK4c fn=asin R=1e6 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), double(real(y)), double(imag(y)));
x = complex(single(1e3),single(1e3));   y = atanh(x);
fprintf('SK4d fn=atanh R=1e3 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), double(real(y)), double(imag(y)));
x = complex(single(1e6),single(1e6));   y = atanh(x);
fprintf('SK4e fn=atanh R=1e6 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), double(real(y)), double(imag(y)));

% --- 张量（double）K4 / F5 ---
v = [complex(1e16,1e16) complex(1e8,1e8)];  w = asin(v);
fprintf('TT1 fn=asin numel=%d cls=%s\n', numel(v), class(w));
for j = 1:numel(w); fprintf('TT1_e%d re=%.17g im=%.17g\n', j, real(w(j)), imag(w(j))); end
v = [complex(1e16,1e16) complex(1e8,1e8)];  w = atanh(v);
fprintf('TT2 fn=atanh numel=%d cls=%s\n', numel(v), class(w));
for j = 1:numel(w); fprintf('TT2_e%d re=%.17g im=%.17g\n', j, real(w(j)), imag(w(j))); end
v = [complex(Inf,Inf) complex(Inf,-Inf)];   w = asin(v);
fprintf('TT3 fn=asin numel=%d cls=%s\n', numel(v), class(w));
for j = 1:numel(w); fprintf('TT3_e%d re=%.17g im=%.17g\n', j, real(w(j)), imag(w(j))); end
v = [complex(Inf,Inf) complex(Inf,-Inf)];   w = atanh(v);
fprintf('TT4 fn=atanh numel=%d cls=%s\n', numel(v), class(w));
for j = 1:numel(w); fprintf('TT4_e%d re=%.17g im=%.17g\n', j, real(w(j)), imag(w(j))); end

fprintf('PROBE_END=inv_probe_f32_k4f5\n');
