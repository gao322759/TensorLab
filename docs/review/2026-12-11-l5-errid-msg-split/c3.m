fprintf('BEGIN c3\n');
try
  R = 'a:b c:d' * 2;
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END c3\n');