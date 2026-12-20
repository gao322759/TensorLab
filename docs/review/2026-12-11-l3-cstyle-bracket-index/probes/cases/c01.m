try
  c = {[1] [2]};
  disp(size(c));
  disp(c{1});
  disp(c{2});
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
