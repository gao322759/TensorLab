fprintf('BEGIN b2\n');
try
  R = sqrt(true);
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END b2\n');