% inv_probe_k4_f5.m — INV-INF 真值 第 2 批：K4（大有限非轴向）+ F5（双 Inf）+ atanh(2) 对照
% 口径：tag + re/im（%.17g）+ 1/re（判 ±0）+ isreal + class
fprintf('PROBE=inv_probe_k4_f5\n');
fprintf('MATLAB_VERSION=%s\n', version);

x = complex(1e16,1e16);  y = asin(x);
fprintf('K4a fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(1e8,1e8);    y = asin(x);
fprintf('K4b fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(1e16,-1e16); y = asin(x);
fprintf('K4c fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(1e16,1e16);  y = atanh(x);
fprintf('K4d fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(1e8,1e8);    y = atanh(x);
fprintf('K4e fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(Inf,Inf);    y = asin(x);
fprintf('F5a fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(Inf,-Inf);   y = asin(x);
fprintf('F5b fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(Inf,Inf);    y = atanh(x);
fprintf('F5c fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(Inf,-Inf);   y = atanh(x);
fprintf('F5d fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

y = atanh(2);
fprintf('R7 fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', 2, 0, real(y), imag(y), 1/real(y), isreal(y), class(y));

fprintf('PROBE_END=inv_probe_k4_f5\n');
