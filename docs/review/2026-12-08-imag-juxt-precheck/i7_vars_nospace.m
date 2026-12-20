a = 1; b = 2;
c1 = [a -b];
fprintf('c1_bracket_space size=%d %d numel=%d class=%s\n', size(c1), numel(c1), class(c1));
for k = 1:numel(c1)
    fprintf('  e%d re=%.17g im=%.17g\n', k, real(c1(k)), imag(c1(k)));
end
c2 = [a - b];
fprintf('c2_bracket_bothspace size=%d %d numel=%d class=%s\n', size(c2), numel(c2), class(c2));
for k = 1:numel(c2)
    fprintf('  e%d re=%.17g im=%.17g\n', k, real(c2(k)), imag(c2(k)));
end
c3 = [a-b];
fprintf('c3_bracket_nospace size=%d %d numel=%d class=%s\n', size(c3), numel(c3), class(c3));
for k = 1:numel(c3)
    fprintf('  e%d re=%.17g im=%.17g\n', k, real(c3(k)), imag(c3(k)));
end
c4 = a-b;
fprintf('c4_bare_nospace size=%d %d numel=%d re=%.17g\n', size(c4), numel(c4), real(c4));
