% composite probe 2: cell / matrix alternating (flag-clobber probe)
p = {{1 2} [3 4] {5}};
fprintf('size=%d %d numel=%d\n', size(p), numel(p));
for k = 1:numel(p)
    v = p{k};
    fprintf('e%d class=%s numel=%d\n', k, class(v), numel(v));
end
