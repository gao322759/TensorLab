% g2 UNCATCHED : same expression, no try/catch -> stderr carries the pristine message
fprintf('BEGIN g2\n');
L = logical(mod((1:2)',2));
R = L ~= L;
fprintf('NOERR\n');