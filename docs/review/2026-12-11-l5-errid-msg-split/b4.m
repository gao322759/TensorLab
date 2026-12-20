fprintf('BEGIN b4\n');
try
  R = abs(true) + 1;
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END b4\n');