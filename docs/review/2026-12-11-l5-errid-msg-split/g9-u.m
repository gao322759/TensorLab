% g9 UNCATCHED : same expression, no try/catch -> stderr carries the pristine message
fprintf('BEGIN g9\n');
L = logical(mod((1:9)',2));
R = L ~= L;
fprintf('NOERR\n');