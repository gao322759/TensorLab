% g2 : logical 2 x1  ~=  logical 2 x1  -> 'cannot convert LogicalArray(...) to f64'
fprintf('BEGIN g2\n');
L = logical(mod((1:2)',2));
try
  R = L ~= L;
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END g2\n');