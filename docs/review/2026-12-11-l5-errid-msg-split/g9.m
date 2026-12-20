% g9 : logical 9 x1  ~=  logical 9 x1  -> 'cannot convert LogicalArray(...) to f64'
fprintf('BEGIN g9\n');
L = logical(mod((1:9)',2));
try
  R = L ~= L;
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END g9\n');