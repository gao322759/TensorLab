fprintf('Z17_START\n');
w = which('simulannealbnd');
fprintf('Z17_WHICH %s\n', w);
try
  [x,f] = simulannealbnd(@fnA,[0;0],[],[],[]);
  fprintf('Z17_OK %.17g\n', x(1));
catch err
  fprintf('Z17_ID %s\n', err.identifier);
  fprintf('Z17_MSG %s\n', err.message);
  try
    s = err.stack;
    fprintf('Z17_STACK_NUMEL %d\n', numel(s));
    fprintf('Z17_STACK %s\n', s(1).name);
    fprintf('Z17_STACK_LINE %d\n', s(1).line);
  catch err2
    fprintf('Z17_STACK_ID %s\n', err2.identifier);
    fprintf('Z17_STACK_MSG %s\n', err2.message);
  end
end
fprintf('Z17_END\n');
