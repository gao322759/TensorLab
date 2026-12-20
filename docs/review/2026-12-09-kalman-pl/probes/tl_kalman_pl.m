% kalman P/L 同源性取证 —— TL 侧（冻结锚 tensorlab-v2final-C6BAF980-20261208-220605.exe）
% 与 ml_kalman_pl.m 同标签同规模，只把打印改成 mat2str(v,17) 以避开格式差异。
S1 = ss(-1,1,1,0);
[L1,P1] = kalman(S1,1,1);
fprintf('k1 L=%s\n', mat2str(L1,17));
fprintf('k1 P=%s\n', mat2str(P1,17));
v = (P1*1)/1;
fprintf('k1 gain_from_P=%s\n', mat2str(v,17));
v = (P1*1)/(1 + 1*P1*1);
fprintf('k1 mixed_formula=%s\n', mat2str(v,17));

A2 = [0 1; -2 -3]; C2 = [1 0];
S2 = ss(A2, eye(2), C2, [0 0]);
[L2,P2] = kalman(S2, eye(2), 1);
fprintf('k2 L11=%s\n', mat2str(L2(1,1),17));
fprintf('k2 P11=%s\n', mat2str(P2(1,1),17));
fprintf('k2 L_full=%s\n', mat2str(L2,10));
fprintf('k2 P_full=%s\n', mat2str(P2,10));
v = (P2*C2')/1;
fprintf('k2 gain_from_P=%s\n', mat2str(v,10));
v = (P2*C2')/(1 + C2*P2*C2');
fprintf('k2 mixed_L=%s\n', mat2str(v,10));

% B 是否参与：同一 A/C/Q/R，只把 B 从 eye(2) 换成 [0;1]
S2b = ss(A2, [0;1], C2, 0);
[L2b,P2b] = kalman(S2b, eye(2), 1);
fprintf('k2b L11=%s\n', mat2str(L2b(1,1),17));
fprintf('k2b P11=%s\n', mat2str(P2b(1,1),17));

A3 = [0 1 0; 0 0 1; -1 -2 -3]; C3 = [1 0 0];
S3 = ss(A3, eye(3), C3, [0 0 0]);
[L3,P3] = kalman(S3, eye(3), 1);
fprintf('k3 L11=%s\n', mat2str(L3(1,1),17));
fprintf('k3 P11=%s\n', mat2str(P3(1,1),17));
v = (P3*C3')/(1 + C3*P3*C3');
fprintf('k3 mixed_L11=%s\n', mat2str(v(1,1),17));
