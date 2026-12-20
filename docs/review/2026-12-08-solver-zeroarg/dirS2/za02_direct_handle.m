fprintf('Z02_START\n');
try
  f = @fnA;
  y = f([0 0]);
  fprintf('Z02_Y %.17g\n', y);
catch err
  fprintf('Z02_ID %s\n', err.identifier);
  fprintf('Z02_MSG %s\n', err.message);
end
fprintf('Z02_END\n');
