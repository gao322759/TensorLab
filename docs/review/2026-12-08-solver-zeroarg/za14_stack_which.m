fprintf('Z14_START\n');
ztry('W_sa', 'disp(which(''simulannealbnd''))');
ztry('W_ga', 'disp(which(''ga''))');
ztry('W_fnA', 'disp(which(''fnA''))');
ztry('E_sa', 'disp(exist(''simulannealbnd''))');
fprintf('Z14_TRY1\n');
try
  [x,fval] = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z14_X %.17g\n', x);
catch err
  fprintf('Z14_ID %s\n', err.identifier);
  fprintf('Z14_MSG %s\n', err.message);
  try
    disp(err.stack);
    fprintf('Z14_STACK_OK\n');
  catch err2
    fprintf('Z14_STACK_ID %s\n', err2.identifier);
    fprintf('Z14_STACK_MSG %s\n', err2.message);
  end
end
fprintf('Z14_TRY2\n');
try
  y = simulannealbnd(@fnA, 0, [], [], []);
  fprintf('Z14_SCALAR_Y %.17g\n', y);
catch err
  fprintf('Z14_SCALAR_ID %s\n', err.identifier);
  fprintf('Z14_SCALAR_MSG %s\n', err.message);
end
fprintf('Z14_END\n');
