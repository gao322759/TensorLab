p = [1 -2i 3];
fprintf('size=%d %d numel=%d class=%s\n', size(p), numel(p), class(p));
for k = 1:numel(p)
    fprintf('e%d class=%s re=%.17g im=%.17g\n', k, class(p(k)), real(p(k)), imag(p(k)));
end
