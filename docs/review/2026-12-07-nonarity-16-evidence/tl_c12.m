sys=ss([-1 0;0 -2],[1;1],[1 0],0); Q=eye(2); R=1;
[L,P]=kalman(sys,2*Q,1);
'__CASE_END__'
