fprintf('Z15_START\n');
try
  [x1,f1] = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z15_R1_OK %.17g\n', x1(1));
catch err
  fprintf('Z15_R1_ID %s\n', err.identifier);
  fprintf('Z15_R1_MSG %s\n', err.message);
end
try
  [x2,f2] = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z15_R2_OK %.17g\n', x2(1));
catch err
  fprintf('Z15_R2_ID %s\n', err.identifier);
  fprintf('Z15_R2_MSG %s\n', err.message);
end
fprintf('Z15_END\n');
