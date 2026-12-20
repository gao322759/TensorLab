try
  c = {[1 2][2]};
  disp(c{1});
  disp(size(c));
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
