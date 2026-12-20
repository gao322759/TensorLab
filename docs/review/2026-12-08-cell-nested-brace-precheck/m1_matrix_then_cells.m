% composite probe 1: matrix first, then elements (cell flag must survive the matrix sub-parse)
p = {[1 2] 1 {2 3}};
fprintf('size=%d %d numel=%d\n', size(p), numel(p));
for k = 1:numel(p)
    v = p{k};
    fprintf('e%d class=%s numel=%d\n', k, class(v), numel(v));
end
inner = p{3};
fprintf('inner_size=%d %d\n', size(inner));
