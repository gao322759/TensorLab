try
  fun=@(x) (x-1)^2;
  y=simulannealbnd(fun,0);
  fprintf('M2_OK numel=%d\n', numel(y));
catch err
  fprintf('M2_ID %s\n', err.identifier);
  fprintf('M2_MSG %s\n', err.message);
end
disp('M2_END');
