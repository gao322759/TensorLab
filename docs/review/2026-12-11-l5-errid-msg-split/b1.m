fprintf('BEGIN b1\n');
try
  R = true ~= true;
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END b1\n');