sys = ss([-1 0;0 -2], [1 0;0 1], [1 0], [0 0]);
Q = eye(2);
[L,P] = kalman(sys, 2*Q, 1);
fprintf('nor2 L=[%.15g; %.15g]\n', L(1,1), L(2,1));
fprintf('nor2 P=[%.15g %.15g; %.15g %.15g]\n', P(1,1),P(1,2),P(2,1),P(2,2));
[L2,P2] = kalman(sys, Q, 10);
fprintf('bnd5 L=[%.15g; %.15g]\n', L2(1,1), L2(2,1));
fprintf('bnd5 P=[%.15g %.15g; %.15g %.15g]\n', P2(1,1),P2(1,2),P2(2,1),P2(2,2));
disp('__CASE_END__');
