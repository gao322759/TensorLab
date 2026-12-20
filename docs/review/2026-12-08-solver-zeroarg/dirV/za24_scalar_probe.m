fprintf('Z24_START\n');
try
  [x,f] = simulannealbnd(@fnA, 0, [], [], []);
  fprintf('Z24_NAMED_SCALAR_OK %.17g %.17g\n', x, f);
catch err
  fprintf('Z24_NAMED_SCALAR_ID %s\n', err.identifier);
  fprintf('Z24_NAMED_SCALAR_MSG %s\n', err.message);
end
try
  y = simulannealbnd(@(x) (x(1)-1)^2, 0, [], [], []);
  fprintf('Z24_ANON_SCALAR_OK %.17g\n', y);
catch err
  fprintf('Z24_ANON_SCALAR_ID %s\n', err.identifier);
  fprintf('Z24_ANON_SCALAR_MSG %s\n', err.message);
end
fprintf('Z24_END\n');
