fprintf('Z23_START\n');
try
  y = fnA([0 0]);
  fprintf('Z23_DIRECT %.17g\n', y);
catch err
  fprintf('Z23_DIRECT_ID %s\n', err.identifier);
  fprintf('Z23_DIRECT_MSG %s\n', err.message);
end
try
  f = @fnA;
  y = f([0 0]);
  fprintf('Z23_HANDLE %.17g\n', y);
catch err
  fprintf('Z23_HANDLE_ID %s\n', err.identifier);
  fprintf('Z23_HANDLE_MSG %s\n', err.message);
end
try
  g = @(x) fnA(x);
  y = g([0 0]);
  fprintf('Z23_ANONWRAP %.17g\n', y);
catch err
  fprintf('Z23_ANONWRAP_ID %s\n', err.identifier);
  fprintf('Z23_ANONWRAP_MSG %s\n', err.message);
end
try
  h = @(x) (x-1)^2;
  y = h(2);
  fprintf('Z23_ANONSCALAR %.17g\n', y);
catch err
  fprintf('Z23_ANONSCALAR_ID %s\n', err.identifier);
  fprintf('Z23_ANONSCALAR_MSG %s\n', err.message);
end
fprintf('Z23_END\n');
