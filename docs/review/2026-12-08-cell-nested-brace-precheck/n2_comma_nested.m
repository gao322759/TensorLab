% case n2: p = {1, {2 3}}  -- comma then nested cell
p = {1, {2 3}};
fprintf('size=%d %d numel=%d\n', size(p), numel(p));
inner = p{2};
fprintf('inner_size=%d %d\n', size(inner));
