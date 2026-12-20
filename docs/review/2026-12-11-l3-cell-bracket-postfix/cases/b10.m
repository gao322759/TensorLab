try
  x = [1 2];
  c = {x[2]};
  disp(size(c));
  disp(c{1});
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
