try
  fun=@(x) (x-1)^2;
  y=simulannealbnd(fun,0,[],[],[]);
  fprintf('M4_OK numel=%d\n', numel(y));
catch err
  fprintf('M4_ID %s\n', err.identifier);
  fprintf('M4_MSG %s\n', err.message);
end
disp('M4_END');
