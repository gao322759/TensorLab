fprintf('M9_START\n');
try
  fun=@(x) sum(x.^2);
  y = myprobe(fun,[0;0],[],[],[]);
  fprintf('M9_OK y=%g\n', y);
catch err
  fprintf('M9_ID %s\n', err.identifier);
  fprintf('M9_MSG %s\n', err.message);
end
disp('M9_END');
