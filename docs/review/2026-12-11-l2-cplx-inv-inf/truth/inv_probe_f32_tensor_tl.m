% inv_probe_f32_tensor_tl.m — TL 侧现值采集 · 第 2/3 组（与 inv_probe_f32_tensor.m 同 tag）
% 顺序说明：先跑多元素张量 T1/T2（不依赖 single），再跑 single 组 S1–S4；
% 这样即使 TL 不支持 single()，T 组结果仍已落盘。
fprintf('PROBE=inv_probe_f32_tensor_tl\n');

v1 = [complex(0,Inf) complex(0,-Inf)];
w1 = asin(v1);
fprintf('T1 fn=asin numel=%.17g cls=%s\n', numel(v1), class(w1));
fprintf('T1_e1 re=%.17g im=%.17g invre=%.17g\n', real(w1(1)), imag(w1(1)), 1/real(w1(1)));
fprintf('T1_e2 re=%.17g im=%.17g invre=%.17g\n', real(w1(2)), imag(w1(2)), 1/real(w1(2)));

v2 = [complex(0,Inf) complex(0,-Inf)];
w2 = atanh(v2);
fprintf('T2 fn=atanh numel=%.17g cls=%s\n', numel(v2), class(w2));
fprintf('T2_e1 re=%.17g im=%.17g invre=%.17g\n', real(w2(1)), imag(w2(1)), 1/real(w2(1)));
fprintf('T2_e2 re=%.17g im=%.17g invre=%.17g\n', real(w2(2)), imag(w2(2)), 1/real(w2(2)));

x1 = complex(single(0), single(Inf));  y1 = asin(x1);
fprintf('S1 fn=asin xcls=%s ycls=%s re=%.17g im=%.17g invre=%.17g\n', class(x1), class(y1), real(y1), imag(y1), 1/real(y1));

x2 = complex(single(0), single(Inf));  y2 = atanh(x2);
fprintf('S2 fn=atanh xcls=%s ycls=%s re=%.17g im=%.17g invre=%.17g\n', class(x2), class(y2), real(y2), imag(y2), 1/real(y2));

x3 = complex(single(0), single(1e16));  y3 = asin(x3);
fprintf('S3 fn=asin xcls=%s ycls=%s re=%.17g im=%.17g invre=%.17g\n', class(x3), class(y3), real(y3), imag(y3), 1/real(y3));

x4 = complex(single(0), single(1e16));  y4 = atanh(x4);
fprintf('S4 fn=atanh xcls=%s ycls=%s re=%.17g im=%.17g invre=%.17g\n', class(x4), class(y4), real(y4), imag(y4), 1/real(y4));

fprintf('PROBE_END=inv_probe_f32_tensor_tl\n');
