try
  x = [1 2];
  y = x(false);
  disp(size(y));
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
