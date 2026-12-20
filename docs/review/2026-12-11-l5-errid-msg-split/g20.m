% g20 : logical 20 x1  ~=  logical 20 x1  -> 'cannot convert LogicalArray(...) to f64'
fprintf('BEGIN g20\n');
L = logical(mod((1:20)',2));
try
  R = L ~= L;
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END g20\n');