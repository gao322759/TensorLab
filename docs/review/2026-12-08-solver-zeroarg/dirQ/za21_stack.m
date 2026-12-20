fprintf('Z21_START\n');
try
  [x,f] = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z21_OK\n');
catch err
  fprintf('Z21_ID %s\n', err.identifier);
  fprintf('Z21_MSG %s\n', err.message);
  try
    s = err.stack;
    n = numel(s);
    fprintf('Z21_STACK_N %d\n', n);
    for k = 1:n
      fprintf('Z21_S %d %s %d\n', k, s(k).name, s(k).line);
    end
  catch err2
    fprintf('Z21_STACK_ID %s\n', err2.identifier);
    fprintf('Z21_STACK_MSG %s\n', err2.message);
  end
end
fprintf('Z21_END\n');
