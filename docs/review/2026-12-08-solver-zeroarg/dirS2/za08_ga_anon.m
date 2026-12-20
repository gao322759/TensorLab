fprintf('Z08_START\n');
try
  [x,fval] = ga(@(x) (x(1)-1)^2 + (x(2)-2)^2, 2);
  fprintf('Z08_X %.17g %.17g\n', x(1), x(2));
  fprintf('Z08_FVAL %.17g\n', fval);
catch err
  fprintf('Z08_ID %s\n', err.identifier);
  fprintf('Z08_MSG %s\n', err.message);
end
fprintf('Z08_END\n');
