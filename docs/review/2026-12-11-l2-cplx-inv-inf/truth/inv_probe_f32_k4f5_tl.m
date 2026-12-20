% inv_probe_f32_k4f5_tl.m — TL 侧现值（同 tag；先张量后 single，避免 single 不支持时丢全部结果）
fprintf('PROBE=inv_probe_f32_k4f5_tl\n');

v = [complex(1e16,1e16) complex(1e8,1e8)];
w = asin(v);
fprintf('TT1 fn=asin numel=%.17g cls=%s\n', numel(v), class(w));
fprintf('TT1_e1 re=%.17g im=%.17g\n', real(w(1)), imag(w(1)));
fprintf('TT1_e2 re=%.17g im=%.17g\n', real(w(2)), imag(w(2)));

v = [complex(1e16,1e16) complex(1e8,1e8)];
w = atanh(v);
fprintf('TT2 fn=atanh numel=%.17g cls=%s\n', numel(v), class(w));
fprintf('TT2_e1 re=%.17g im=%.17g\n', real(w(1)), imag(w(1)));
fprintf('TT2_e2 re=%.17g im=%.17g\n', real(w(2)), imag(w(2)));

v = [complex(Inf,Inf) complex(Inf,-Inf)];
w = asin(v);
fprintf('TT3 fn=asin numel=%.17g cls=%s\n', numel(v), class(w));
fprintf('TT3_e1 re=%.17g im=%.17g\n', real(w(1)), imag(w(1)));
fprintf('TT3_e2 re=%.17g im=%.17g\n', real(w(2)), imag(w(2)));

v = [complex(Inf,Inf) complex(Inf,-Inf)];
w = atanh(v);
fprintf('TT4 fn=atanh numel=%.17g cls=%s\n', numel(v), class(w));
fprintf('TT4_e1 re=%.17g im=%.17g\n', real(w(1)), imag(w(1)));
fprintf('TT4_e2 re=%.17g im=%.17g\n', real(w(2)), imag(w(2)));

x = complex(single(Inf),single(Inf));   y = asin(x);
fprintf('SF5a fn=asin xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), real(y), imag(y));
x = complex(single(Inf),single(Inf));   y = atanh(x);
fprintf('SF5b fn=atanh xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), real(y), imag(y));
x = complex(single(Inf),single(-Inf));  y = asin(x);
fprintf('SF5c fn=asin xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), real(y), imag(y));
x = complex(single(Inf),single(-Inf));  y = atanh(x);
fprintf('SF5d fn=atanh xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), real(y), imag(y));

x = complex(single(1e3),single(1e3));   y = asin(x);
fprintf('SK4a fn=asin R=1e3 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), real(y), imag(y));
x = complex(single(1e4),single(1e4));   y = asin(x);
fprintf('SK4b fn=asin R=1e4 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), real(y), imag(y));
x = complex(single(1e6),single(1e6));   y = asin(x);
fprintf('SK4c fn=asin R=1e6 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), real(y), imag(y));
x = complex(single(1e3),single(1e3));   y = atanh(x);
fprintf('SK4d fn=atanh R=1e3 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), real(y), imag(y));
x = complex(single(1e6),single(1e6));   y = atanh(x);
fprintf('SK4e fn=atanh R=1e6 xcls=%s ycls=%s re=%.17g im=%.17g\n', class(x), class(y), real(y), imag(y));

fprintf('PROBE_END=inv_probe_f32_k4f5_tl\n');
