fprintf('M10_START\n');
try
  fun=@(x) sum(x.^2);
  [x,fval] = simulannealbnd(fun,[0;0],[],[],[]);
  fprintf('M10_OK x=%s fval=%g\n', mat2str(x), fval);
catch err
  fprintf('M10_ID %s\n', err.identifier);
  fprintf('M10_MSG %s\n', err.message);
end
disp('M10_END');
