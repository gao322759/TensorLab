B = [1 0; 0 0.5]; D = [0 0];
sys = ss([-1 0;0 -2], B, [1 0], D);
Q = eye(2); R = 1;
[L,P] = kalman(sys, Q, R);
fprintf('size(B)=%d %d\n', size(sys.B,1), size(sys.B,2));
fprintf('L=[%.15g; %.15g]\n', L(1,1), L(2,1));
fprintf('P=[%.15g %.15g; %.15g %.15g]\n', P(1,1),P(1,2),P(2,1),P(2,2));
disp('__CASE_END__');
