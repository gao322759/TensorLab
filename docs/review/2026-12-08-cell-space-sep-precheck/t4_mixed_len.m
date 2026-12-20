p = {1 -2 3};
fprintf('size=%d %d numel=%d\n', size(p), numel(p));
for k = 1:numel(p)
    v = p{k};
    fprintf('e%d class=%s numel=%d', k, class(v), numel(v));
    if isnumeric(v) && isscalar(v)
        fprintf(' val=%g', v);
    end
    fprintf('\n');
end
