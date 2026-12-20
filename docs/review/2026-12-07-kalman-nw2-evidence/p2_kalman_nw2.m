B = [1 0; 0 1]; D = [0 0];
sys = ss([-1 0;0 -2], B, [1 0], D);
Q = eye(2); R = 1;
[L,P] = kalman(sys, Q, R);
disp(size(L));
disp(size(P));
fprintf('%.15g %.15g\n', L(1,1), L(2,1));
fprintf('%.15g %.15g %.15g\n', P(1,1), P(1,2), P(2,2));
disp('__CASE_END__');
