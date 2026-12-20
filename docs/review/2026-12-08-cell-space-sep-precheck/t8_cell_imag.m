p = {1 -2i};
fprintf('size=%d %d numel=%d\n', size(p), numel(p));
for k = 1:numel(p)
    v = p{k};
    fprintf('e%d class=%s numel=%d', k, class(v), numel(v));
    if isnumeric(v) && isscalar(v)
        fprintf(' val=%s', num2str(v));
    end
    fprintf('\n');
end
