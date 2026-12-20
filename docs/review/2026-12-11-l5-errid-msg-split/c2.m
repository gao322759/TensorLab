fprintf('BEGIN c2\n');
try
  R = {'a:b'} + 1;
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END c2\n');