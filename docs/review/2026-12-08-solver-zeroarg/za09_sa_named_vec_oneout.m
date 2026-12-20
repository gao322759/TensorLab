fprintf('Z09_START\n');
try
  x = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z09_X %.17g %.17g\n', x(1), x(2));
catch err
  fprintf('Z09_ID %s\n', err.identifier);
  fprintf('Z09_MSG %s\n', err.message);
end
fprintf('Z09_END\n');
