sys = ss([-1 0;0 -2], [1 0;0 1], [1 0], [0 0]);
Q = eye(2);
[L,P] = kalman(sys, Q, 0);
disp('no error');
disp('__CASE_END__');
