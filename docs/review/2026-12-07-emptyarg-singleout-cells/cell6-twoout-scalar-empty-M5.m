fprintf('M5_START\n');
try
  fun=@(x) (x-1)^2;
  [x,fval] = simulannealbnd(fun,0,[],[],[]);
  fprintf('M5_OK %g %g\n', x, fval);
catch err
  fprintf('M5_ID %s\n', err.identifier);
  fprintf('M5_MSG %s\n', err.message);
end
disp('M5_END');
