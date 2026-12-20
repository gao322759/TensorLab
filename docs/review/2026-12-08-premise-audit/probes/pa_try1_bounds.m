[x,fval] = simulannealbnd(@fnA,[0;0],[-5;-5],[5;5],[]);
fprintf("T1_X %g %g\n", x(1), x(2));
fprintf("T1_FVAL %.17g\n", fval);
