% case n1b: a is a CELL, p = {a{1}}  -- no space: does '{' index the element?
a = {7};
p = {a{1}};
fprintf('size=%d %d numel=%d\n', size(p), numel(p));
for k = 1:numel(p)
    v = p{k};
    fprintf('e%d class=%s\n', k, class(v));
    if isnumeric(v) && isscalar(v)
        fprintf('e%d val=%g\n', k, v);
    end
end
