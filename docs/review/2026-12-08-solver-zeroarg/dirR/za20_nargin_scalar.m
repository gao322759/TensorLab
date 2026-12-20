fprintf('Z20_START\n');
try
  zap5(1, 2, 3, 4, 5);
catch err
  fprintf('Z20_ID %s\n', err.identifier);
  fprintf('Z20_MSG %s\n', err.message);
end
try
  y = simulannealbnd(@(x) (x-1)^2, 0, [], [], []);
  fprintf('Z20_SCALAR %.17g\n', y);
catch err
  fprintf('Z20_SCALAR_ID %s\n', err.identifier);
  fprintf('Z20_SCALAR_MSG %s\n', err.message);
end
try
  y2 = fnA([0 0]);
  fprintf('Z20_FNA %.17g\n', y2);
catch err
  fprintf('Z20_FNA_ID %s\n', err.identifier);
  fprintf('Z20_FNA_MSG %s\n', err.message);
end
fprintf('Z20_END\n');
