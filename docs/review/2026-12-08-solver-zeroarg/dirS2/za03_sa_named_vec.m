fprintf('Z03_START\n');
try
  [x,fval] = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z03_X %.17g %.17g\n', x(1), x(2));
  fprintf('Z03_FVAL %.17g\n', fval);
catch err
  fprintf('Z03_ID %s\n', err.identifier);
  fprintf('Z03_MSG %s\n', err.message);
end
fprintf('Z03_END\n');
