% K13/control canary case 3 —— 对应 k13_control_dir_c2d_zoh_matches_analytic_scalar
sys = ss(-1, 1, 1, 0);
sysd = c2d(sys, 0.1);
[Ad, Bd, Cd, Dd] = ssdata(sysd);
fprintf('%.10g\n', Ad(1, 1));
fprintf('%.10g\n', Bd(1));
fprintf('%.10g\n', Cd(1));
fprintf('%.10g\n', Dd);
