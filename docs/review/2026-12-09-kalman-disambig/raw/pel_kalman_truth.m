% PEL independent probe (platform-eng-lead): kalman steady-state truth, MATLAB R2026a
% Purpose: independent re-measurement for TL-ADDENDUM08-KALMAN-DISAMBIG.
% ASCII only on purpose (no CJK in this file; avoids console codepage issues).
% Does NOT modify any project file. Writes one key=value pair per line.
format long g
fid = 1;

% ================= scale 1: 1x1, S=ss(-1,1,1,0), Q=1, R=1 =================
S1 = ss(-1,1,1,0);
[k1,L1,P1] = kalman(S1,1,1);
fprintf(fid,'S1_L=%.17g\n',        L1);
fprintf(fid,'S1_P=%.17g\n',        P1);
fprintf(fid,'S1_Lcont=%.17g\n',    (P1*1')/1);
fprintf(fid,'S1_Lmixed=%.17g\n',   (P1*1')/(1+1*P1*1'));
fprintf(fid,'S1_ARE=%.17g\n',      -1*P1 + P1*(-1)' - P1*1'*1*P1 + 1);

% ================= scale 2: 2x2, G=eye(2), QN=eye(2), R=1 =================
A2 = [0 1; -2 -3]; C2 = [1 0];
S2 = ss(A2, eye(2), C2, 0);
[k2,L2,P2] = kalman(S2, eye(2), 1);
fprintf(fid,'S2_L11=%.17g\n',     L2(1,1));
fprintf(fid,'S2_L21=%.17g\n',     L2(2,1));
fprintf(fid,'S2_P11=%.17g\n',     P2(1,1));
fprintf(fid,'S2_P12=%.17g\n',     P2(1,2));
fprintf(fid,'S2_P22=%.17g\n',     P2(2,2));
fprintf(fid,'S2_Lfull=%s\n',      mat2str(L2,17));
fprintf(fid,'S2_Pfull=%s\n',      mat2str(P2,17));
Lc2 = (P2*C2')/1;                 fprintf(fid,'S2_Lcont11=%.17g\n', Lc2(1,1));
Lm2 = (P2*C2')/(1+C2*P2*C2');     fprintf(fid,'S2_Lmixed11=%.17g\n', Lm2(1,1));
Rr2 = A2*P2 + P2*A2' - P2*C2'*C2*P2 + eye(2);
fprintf(fid,'S2_ARE_maxabs=%.3e\n', max(abs(Rr2(:))));

% ================= scale 3: 3x3, G=eye(3), QN=eye(3), R=1 =================
A3 = [0 1 0; 0 0 1; -1 -2 -3]; C3 = [1 0 0];
S3 = ss(A3, eye(3), C3, 0);
[k3,L3,P3] = kalman(S3, eye(3), 1);
fprintf(fid,'S3_L11=%.17g\n',     L3(1,1));
fprintf(fid,'S3_P11=%.17g\n',     P3(1,1));
fprintf(fid,'S3_Lfull=%s\n',      mat2str(L3,17));
fprintf(fid,'S3_Pfull=%s\n',      mat2str(P3,17));
Lc3 = (P3*C3')/1;                 fprintf(fid,'S3_Lcont11=%.17g\n', Lc3(1,1));
Lm3 = (P3*C3')/(1+C3*P3*C3');     fprintf(fid,'S3_Lmixed11=%.17g\n', Lm3(1,1));
Rr3 = A3*P3 + P3*A3' - P3*C3'*C3*P3 + eye(3);
fprintf(fid,'S3_ARE_maxabs=%.3e\n', max(abs(Rr3(:))));

% ===== adversarial.rs:288 system: B=[0;1] => 1 noise input, but QN=eye(2) =====
Sa = ss([0 1; -2 -3], [0;1], [1 0], 0);
try
    [ka,La,Pa] = kalman(Sa, eye(2), 1);
    fprintf(fid,'SA_status=OK\n');
    fprintf(fid,'SA_L11=%.17g\n', La(1,1));
    fprintf(fid,'SA_P11=%.17g\n', Pa(1,1));
catch ME
    fprintf(fid,'SA_status=ERR\n');
    fprintf(fid,'SA_id=%s\n', ME.identifier);
    fprintf(fid,'SA_msg=%s\n', strrep(ME.message, newline, ' | '));
end

% ===== adversarial.rs:298 R=0 singular case =====
try
    [kb,Lb,Pb] = kalman(ss(-1,1,1,0), 1, 0);
    fprintf(fid,'SR0_status=OK\n');
catch ME
    fprintf(fid,'SR0_status=ERR\n');
    fprintf(fid,'SR0_id=%s\n', ME.identifier);
end

fprintf(fid,'DONE\n');
