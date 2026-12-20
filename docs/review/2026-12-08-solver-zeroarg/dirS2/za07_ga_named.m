fprintf('Z07_START\n');
try
  [x,fval] = ga(@fnA,2);
  fprintf('Z07_X %.17g %.17g\n', x(1), x(2));
  fprintf('Z07_FVAL %.17g\n', fval);
catch err
  fprintf('Z07_ID %s\n', err.identifier);
  fprintf('Z07_MSG %s\n', err.message);
end
fprintf('Z07_END\n');
