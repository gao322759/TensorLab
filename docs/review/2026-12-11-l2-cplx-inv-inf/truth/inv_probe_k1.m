% inv_probe_k1.m — INV-INF 真值取件 · 第 1 组：±0 / K1（复数类型实轴输入）
% 口径：每格 tag + 输入 re/im + 输出 re/im + 1/re（判 ±0）+ isreal + class；数值一律 %.17g
% 说明：1/re 得 -Inf 才算 -0；%.17g 打印的 0 不算 ±0 证据（Leader 约束 4）
fprintf('PROBE=inv_probe_k1\n');
fprintf('MATLAB_VERSION=%s\n', version);
names = {'Z1','Z2','Z3','Z4','Z5','Z6','Z7','Z8','Z9','Z10','Z11','Z12'};
fns   = {'asin','asin','asin','asin','asin','asin','atanh','atanh','atanh','atanh','asin','atanh'};
vals  = { complex(-0,0), complex(0,0), complex(1e-16,0), complex(-1e-16,0), ...
          complex(2,0), 2, ...
          complex(-0,0), complex(1e-16,0), complex(-1e-16,0), complex(2,0), ...
          complex(Inf,0), complex(Inf,0) };
for k = 1:numel(names)
    x  = vals{k};
    y  = feval(fns{k}, x);
    re = real(y);
    im = imag(y);
    inv = 1/re;
    fprintf('%s fn=%s xre=%.17g xim=%.17g | re=%.17g im=%.17g invre=%.17g isreal=%d class=%s\n', ...
        names{k}, fns{k}, real(x), imag(x), re, im, inv, isreal(y), class(y));
end
fprintf('PROBE_END=inv_probe_k1\n');
