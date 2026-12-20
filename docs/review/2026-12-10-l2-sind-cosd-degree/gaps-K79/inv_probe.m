% inv_probe.m -- complex part must be printed as two real scalars
v = [1e16, -1e16, 1e-16, -1e-16];
names = {'asind', 'acscd', 'asecd'};
for i = 1:numel(v)
    t = v(i);
    a = asind(t);
    fprintf('P%d asind  t=%.17g re=%.17g im=%.17g isreal=%d\n', i, t, real(a), imag(a), isreal(a));
    b = acscd(t);
    fprintf('P%d acscd  t=%.17g re=%.17g im=%.17g isreal=%d\n', i, t, real(b), imag(b), isreal(b));
    c = asecd(t);
    fprintf('P%d asecd  t=%.17g re=%.17g im=%.17g isreal=%d\n', i, t, real(c), imag(c), isreal(c));
end
fprintf('VER=%s\n', version);
