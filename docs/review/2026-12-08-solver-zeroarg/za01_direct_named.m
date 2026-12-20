fprintf('Z01_START\n');
try
  y = fnA([0 0]);
  fprintf('Z01_Y %.17g\n', y);
catch err
  fprintf('Z01_ID %s\n', err.identifier);
  fprintf('Z01_MSG %s\n', err.message);
end
fprintf('Z01_END\n');
