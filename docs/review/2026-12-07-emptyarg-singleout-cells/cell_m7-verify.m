fprintf('M7_START\n');
try
  fun=@(x) (x(1)-1)^2+(x(2)-2)^2;
  [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[],[],[],[]);
  fprintf('M7_OK x=%s fval=%g ef=%g\n', mat2str(x), fval, ef);
catch err
  fprintf('M7_ID %s\n', err.identifier);
  fprintf('M7_MSG %s\n', err.message);
end
disp('M7_END');
