fprintf('BEGIN b3\n');
try
  R = logical(mod((1:4)',2)) .* true;
  fprintf('NOERR\n');
catch e
  fprintf('ID=[%s]\n', e.identifier);
  fprintf('MSG=[%s]\n', e.message);
end
fprintf('END b3\n');