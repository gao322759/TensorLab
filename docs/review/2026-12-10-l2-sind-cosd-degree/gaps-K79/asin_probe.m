% asin_probe.m -- does the asin kernel itself lose tiny arguments?
v = [1e-16, -1e-16, 1e-300, 5e-324, 1e-8];
for i = 1:numel(v)
    t = v(i);
    a = asin(t);
    fprintf('A%d  t=%.17g  asin=%.17g  asin_deg=%.17g  t_over_asin=%.17g\n', i, t, a, a * (180 / pi), t / a);
end
fprintf('VER=%s\n', version);
