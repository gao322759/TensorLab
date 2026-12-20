try
  x = 5;
  c = {x[1]};
  disp(size(c));
  disp(c{1});
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
