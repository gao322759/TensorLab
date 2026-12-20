% kalman P/L 同源性取证 —— MATLAB R2026a 侧（连续型等价式）
% 1×1：S=ss(-1,1,1,0)，QN=1，RN=1（1 个噪声输入 ⇒ QN 1×1，合法）
S1 = ss(-1,1,1,0);
[k1,L1,P1] = kalman(S1,1,1);
fprintf('k1 L=%.17g\n', L1);
fprintf('k1 P=%.17g\n', P1);
fprintf('k1 gain_from_P=%.17g\n', (P1*1')/1);
fprintf('k1 mixed_formula=%.17g\n', (P1*1')/(1 + 1*P1*1'));
fprintf('k1 ARE_resid=%.3e\n', -1*P1 + P1*(-1)' - P1*1'*(1/1)*1*P1 + 1);

% 2×2：A=[0 1;-2 -3]，C=[1 0]。要让状态噪声协方差 = eye(2)（= TL 侧 Q），
% 必须给 2 个噪声输入 G=eye(2) 且 QN=eye(2)：QN 的行列数必须等于输入个数。
A2 = [0 1; -2 -3]; C2 = [1 0];
S2 = ss(A2, eye(2), C2, 0);
[k2,L2,P2] = kalman(S2, eye(2), 1);
fprintf('k2 L11=%.17g\n', L2(1,1));
fprintf('k2 P11=%.17g\n', P2(1,1));
fprintf('k2 L_full=%s\n', mat2str(L2,10));
fprintf('k2 P_full=%s\n', mat2str(P2,10));
fprintf('k2 gain_from_P=%s\n', mat2str((P2*C2')/1,10));
fprintf('k2 mixed_L=%s\n', mat2str((P2*C2')/(1 + C2*P2*C2'),10));
fprintf('k2 ARE_resid=%s\n', mat2str(A2*P2 + P2*A2' - P2*C2'*(1/1)*C2*P2 + eye(2),3));

% 3×3：再一个规模
A3 = [0 1 0; 0 0 1; -1 -2 -3]; C3 = [1 0 0];
S3 = ss(A3, eye(3), C3, 0);
[k3,L3,P3] = kalman(S3, eye(3), 1);
fprintf('k3 L11=%.17g\n', L3(1,1));
fprintf('k3 P11=%.17g\n', P3(1,1));
Pk3 = (P3*C3')/(1 + C3*P3*C3');
fprintf('k3 mixed_L11=%.17g\n', Pk3(1,1));
fprintf('k3 ARE_resid=%s\n', mat2str(A3*P3 + P3*A3' - P3*C3'*(1/1)*C3*P3 + eye(3),3));
