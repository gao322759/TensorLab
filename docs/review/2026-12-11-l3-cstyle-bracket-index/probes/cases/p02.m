try
  y = {1}[2];
  disp(y);
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
