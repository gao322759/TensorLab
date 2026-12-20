% g20 UNCATCHED : same expression, no try/catch -> stderr carries the pristine message
fprintf('BEGIN g20\n');
L = logical(mod((1:20)',2));
R = L ~= L;
fprintf('NOERR\n');