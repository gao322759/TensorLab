fprintf('Z05_START\n');
try
  y = simulannealbnd(@(x) (x-1)^2, 0, [], [], []);
  fprintf('Z05_Y %.17g\n', y);
catch err
  fprintf('Z05_ID %s\n', err.identifier);
  fprintf('Z05_MSG %s\n', err.message);
end
fprintf('Z05_END\n');
