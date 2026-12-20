% case n1: a = 1 (double); p = {a{1}}  -- exactly the cell the leader asked for
a = 1;
p = {a{1}};
fprintf('size=%d %d numel=%d\n', size(p), numel(p));
for k = 1:numel(p)
    v = p{k};
    fprintf('e%d class=%s\n', k, class(v));
end
