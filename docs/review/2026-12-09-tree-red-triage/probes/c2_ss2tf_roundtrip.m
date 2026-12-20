% K13/control canary case 2 —— 对应 k13_control_dir_ss2tf_roundtrip_recovers_transfer_function
A = [-3 -2; 1 0];
B = [1; 0];
C = [0 1];
D = 0;
[num, den] = ss2tf(A, B, C, D);
fprintf('%.10g\n', den(1));
fprintf('%.10g\n', den(2));
fprintf('%.10g\n', den(3));
fprintf('%.10g\n', num(end));
