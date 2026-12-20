fprintf('Z16_START\n');
disp('warmup');
try
  [x,f] = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z16_OK %.17g\n', x(1));
catch err
  fprintf('Z16_ID %s\n', err.identifier);
  fprintf('Z16_MSG %s\n', err.message);
end
fprintf('Z16_END\n');
