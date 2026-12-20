try
  c = {[1][2]};
  disp(size(c));
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
