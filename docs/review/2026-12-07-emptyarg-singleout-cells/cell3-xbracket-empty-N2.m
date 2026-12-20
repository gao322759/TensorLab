fprintf('N2_START\n');
try
  fun=@(x) (x-1)^2;
  [x] = simulannealbnd(fun,0,[],[],[]);
  fprintf('N2_OK %g\n', x);
catch err
  fprintf('N2_ID %s\n', err.identifier);
  fprintf('N2_MSG %s\n', err.message);
end
disp('N2_END');
