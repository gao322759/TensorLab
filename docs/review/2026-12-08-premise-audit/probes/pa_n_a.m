[x,fval] = simulannealbnd(@fnA,[0;0],[],[],[]);
fprintf('NA_X %g %g\n', x(1), x(2));
fprintf('NA_FVAL %.17g\n', fval);
