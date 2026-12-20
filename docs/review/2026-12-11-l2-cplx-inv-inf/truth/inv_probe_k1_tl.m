% inv_probe_k1_tl.m — TL 侧现值采集 · 第 1 组：±0 / K1（与 inv_probe_k1.m 同 tag、同口径）
% 说明：TL 侧单独成文件（不用 feval / 双参数 size），逐格直调，避免不支持的内建中断整轮。
fprintf('PROBE=inv_probe_k1_tl\n');

x = complex(-0,0);  y = asin(x);
fprintf('Z1 fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(0,0);  y = asin(x);
fprintf('Z2 fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(1e-16,0);  y = asin(x);
fprintf('Z3 fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(-1e-16,0);  y = asin(x);
fprintf('Z4 fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(2,0);  y = asin(x);
fprintf('Z5 fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

y = asin(2);
fprintf('Z6 fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', 2, 0, real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(-0,0);  y = atanh(x);
fprintf('Z7 fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(1e-16,0);  y = atanh(x);
fprintf('Z8 fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(-1e-16,0);  y = atanh(x);
fprintf('Z9 fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(2,0);  y = atanh(x);
fprintf('Z10 fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(Inf,0);  y = asin(x);
fprintf('Z11 fn=asin xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

x = complex(Inf,0);  y = atanh(x);
fprintf('Z12 fn=atanh xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', real(x), imag(x), real(y), imag(y), 1/real(y), isreal(y), class(y));

fprintf('PROBE_END=inv_probe_k1_tl\n');
