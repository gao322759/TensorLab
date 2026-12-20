p = [2i];
fprintf('size=%d %d numel=%d class=%s\n', size(p), numel(p), class(p));
for k = 1:numel(p)
    fprintf('e%d class=%s re=%.17g im=%.17g\n', k, class(p(k)), real(p(k)), imag(p(k)));
end
q = [2 i];
fprintf('q_bracket_two_i size=%d %d numel=%d class=%s\n', size(q), numel(q), class(q));
for k = 1:numel(q)
    fprintf('  e%d class=%s re=%.17g im=%.17g\n', k, class(q(k)), real(q(k)), imag(q(k)));
end
