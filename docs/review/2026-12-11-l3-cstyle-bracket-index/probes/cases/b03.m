try
  c = {[1 2][3]};
  disp(size(c));
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
