fprintf('Z10_START\n');
try
  a = zaw1(@fnA, [0;0]);
  fprintf('Z10_NAMED %.17g\n', a);
catch err
  fprintf('Z10_NAMED_ID %s\n', err.identifier);
  fprintf('Z10_NAMED_MSG %s\n', err.message);
end
try
  b = zaw1(@(x) (x(1)-1)^2 + (x(2)-2)^2, [0;0]);
  fprintf('Z10_ANON %.17g\n', b);
catch err
  fprintf('Z10_ANON_ID %s\n', err.identifier);
  fprintf('Z10_ANON_MSG %s\n', err.message);
end
fprintf('Z10_END\n');
