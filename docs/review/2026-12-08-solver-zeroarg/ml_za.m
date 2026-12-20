disp('MZA_START');
try
  [x, fval] = simulannealbnd(@fnA, [0;0], [], [], []);
  fprintf('MZA_SA_X %g %g\n', x(1), x(2));
  fprintf('MZA_SA_FVAL %.17g\n', fval);
catch err
  fprintf('MZA_SA_ID %s\n', err.identifier);
  fprintf('MZA_SA_MSG %s\n', err.message);
end
try
  [xg, fg] = ga(@fnA, 2);
  fprintf('MZA_GA_X %g %g\n', xg(1), xg(2));
  fprintf('MZA_GA_FVAL %.17g\n', fg);
catch err
  fprintf('MZA_GA_ID %s\n', err.identifier);
  fprintf('MZA_GA_MSG %s\n', err.message);
end
try
  y = simulannealbnd(@(x) (x-1)^2, 0, [], [], []);
  fprintf('MZA_SA_ANON_SCALAR %.17g\n', y);
catch err
  fprintf('MZA_SA_ANON_SCALAR_ID %s\n', err.identifier);
  fprintf('MZA_SA_ANON_SCALAR_MSG %s\n', err.message);
end
disp('MZA_END');
