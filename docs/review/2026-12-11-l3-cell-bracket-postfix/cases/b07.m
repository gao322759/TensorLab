try
  c = {1[1]};
  disp(class(c{1}));
  disp(size(c));
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
