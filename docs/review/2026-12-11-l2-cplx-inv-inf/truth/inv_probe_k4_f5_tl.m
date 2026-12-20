% inv_probe_k4_f5_tl.m — TL 侧现值（同 tag，逐格直调）
fprintf('PROBE=inv_probe_k4_f5_tl\n');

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

fprintf('PROBE_END=inv_probe_k4_f5_tl\n');
