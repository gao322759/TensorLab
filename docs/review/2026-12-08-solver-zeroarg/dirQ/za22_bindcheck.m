fprintf('Z22_START\n');
try
  y = simulannealbnd(@fnA,[0;0],[],[],[],1);
  fprintf('Z22_6_OK\n');
catch err
  fprintf('Z22_6_ID %s\n', err.identifier);
  fprintf('Z22_6_MSG %s\n', err.message);
end
try
  y = simulannealbnd(@fnA);
  fprintf('Z22_1_OK\n');
catch err
  fprintf('Z22_1_ID %s\n', err.identifier);
  fprintf('Z22_1_MSG %s\n', err.message);
end
try
  y = fnA(1,2);
  fprintf('Z22_FNA2_OK\n');
catch err
  fprintf('Z22_FNA2_ID %s\n', err.identifier);
  fprintf('Z22_FNA2_MSG %s\n', err.message);
end
fprintf('Z22_END\n');
