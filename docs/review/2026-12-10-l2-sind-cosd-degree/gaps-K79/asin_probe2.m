% asin_probe2.m -- locate the threshold where the asin kernel returns 0
v = [1e-9, 1e-10, 1e-11, 1e-12, 1e-13, 1e-14, 1e-15, 1e-16, 1e-17, 2e-16, 1e-15/2];
for i = 1:numel(v)
    t = v(i);
    a = asin(t);
    r = 0;
    if a ~= 0
        r = t / a;
    end
    fprintf('B%d  t=%.17g  asin=%.17g  t_over_asin=%.17g\n', i, t, a, r);
end
fprintf('VER=%s\n', version);
