[x,fval] = simulannealbnd(@fnB,[0;0],[],[],[]);
fprintf('NB_X %g %g\n', x(1), x(2));
fprintf('NB_FVAL %.17g\n', fval);
