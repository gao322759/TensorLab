xs = [0, -0, 90, 270, -270, 180, -180, 360, -360, 1e6, 1e9, 1e12, 1e15, 1e16, 89.9999999999, 180.0000000001];
for i = 1:numel(xs)
    x = xs(i);
    sec1 = secd(x);
    csc1 = cscd(x);
    cot1 = cotd(x);
    fprintf('Q%d  x=%.17g  secd=%.17g  cscd=%.17g  cotd=%.17g\n', i, x, sec1, csc1, cot1);
end
y = [1, -1, 1e16, -1e16, 1e-16, 0];
for i = 1:numel(y)
    t = y(i);
    fprintf('R%d  atand=%.17g  acotd=%.17g  asind=%.17g\n', i, atand(t), acotd(t), asind(t));
end
z = [1e16, -1e16, 1, -1, 0];
for i = 1:numel(z)
    t = z(i);
    fprintf('S%d  acscd=%.17g  asecd=%.17g\n', i, acscd(t), asecd(t));
end
fprintf('T1  atan2d(0,-1)=%.17g  atan2d(-0,-1)=%.17g  atan2d(1,0)=%.17g\n', atan2d(0, -1), atan2d(-0, -1), atan2d(1, 0));
