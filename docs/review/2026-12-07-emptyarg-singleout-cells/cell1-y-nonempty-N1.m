fprintf('N1_START\n');
try
  fun=@(x) (x-1)^2;
  y = simulannealbnd(fun,0,1,9,[]);
  fprintf('N1_OK %g\n', y);
catch err
  fprintf('N1_ID %s\n', err.identifier);
  fprintf('N1_MSG %s\n', err.message);
end
disp('N1_END');
