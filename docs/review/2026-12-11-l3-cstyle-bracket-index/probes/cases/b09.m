try
  c = {1 {2}};
  disp(size(c));
  disp(c{2}{1});
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
