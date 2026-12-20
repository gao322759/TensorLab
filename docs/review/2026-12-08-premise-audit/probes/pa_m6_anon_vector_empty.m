fprintf('M6_START\n');
try
  fun=@(x) (x-1)^2;
  [x,fval] = simulannealbnd(fun,[0;0],[],[],[]);
  fprintf('M6_OK %g %g\n', x, fval);
catch err
  fprintf('M6_ID %s\n', err.identifier);
  fprintf('M6_MSG %s\n', err.message);
end
disp('M6_END');
