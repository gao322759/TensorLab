fprintf('M8_START\n');
try
  fun=@tl_testobj_quad2;
  [x,fval]=simulannealbnd(fun,[0;0],[],[],[]);
  fprintf('M8_OK x=%s fval=%g\n', mat2str(x), fval);
catch err
  fprintf('M8_ID %s\n', err.identifier);
  fprintf('M8_MSG %s\n', err.message);
end
disp('M8_END');
