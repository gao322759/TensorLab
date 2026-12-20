p = {1 -2i};
fprintf('size=%d %d numel=%d class=%s\n', size(p), numel(p), class(p));
for k = 1:numel(p)
    v = p{k};
    fprintf('e%d class=%s numel=%d\n', k, class(v), numel(v));
    for j = 1:numel(v)
        fprintf('  v%d re=%.17g im=%.17g\n', j, real(v(j)), imag(v(j)));
    end
end
