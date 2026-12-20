fprintf('Z11_START\n');
try
  y = simulannealbnd(@fnA,[0 0],[],[],[]);
  fprintf('Z11_Y %.17g\n', y);
catch err
  fprintf('Z11_ID %s\n', err.identifier);
  fprintf('Z11_MSG %s\n', err.message);
end
try
  z = simulannealbnd(@(x) (x(1)-1)^2 + (x(2)-2)^2, [0 0], [], [], []);
  fprintf('Z11_ANON_Y %.17g\n', z);
catch err
  fprintf('Z11_ANON_ID %s\n', err.identifier);
  fprintf('Z11_ANON_MSG %s\n', err.message);
end
fprintf('Z11_END\n');
