fun = @(x) (x-1)^2;
y = simulannealbnd(fun,0,[],[],[]);
fprintf("NA2_Y %.17g\n", y);
