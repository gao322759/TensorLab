fprintf('BEGIN b5\n');
try
  R = logical([1 0 1]) * 2;
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END b5\n');