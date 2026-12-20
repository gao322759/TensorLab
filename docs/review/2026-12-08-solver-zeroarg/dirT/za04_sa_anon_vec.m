fprintf('Z04_START\n');
try
  fun = @(x) (x-1)^2;
  [x,fval] = simulannealbnd(fun,[0;0],[],[],[]);
  fprintf('Z04_X %.17g %.17g\n', x(1), x(2));
  fprintf('Z04_FVAL %.17g\n', fval);
catch err
  fprintf('Z04_ID %s\n', err.identifier);
  fprintf('Z04_MSG %s\n', err.message);
end
fprintf('Z04_END\n');
