% 用例里的字面调用是否在 MATLAB 合法：S 只有 1 个输入，QN 给 eye(2) 应被拒绝
Sbad = ss([0 1;-2 -3],[0;1],[1 0],0);
try
    [kb,Lb,Pb] = kalman(Sbad, eye(2), 1);
    fprintf('bad_qn2 NOERROR L11=%.17g P11=%.17g\n', Lb(1,1), Pb(1,1));
catch ME
    fprintf('bad_qn2 ERRID=%s\n', ME.identifier);
    fprintf('bad_qn2 MSG=%s\n', ME.message);
end
% 同一系统、QN 合法（1×1）时的连续解：此时状态噪声协方差 = B*1*B' = [0 0;0 1]
try
    [kb2,Lb2,Pb2] = kalman(Sbad, 1, 1);
    fprintf('qn1 L_full=%s\n', mat2str(Lb2,10));
    fprintf('qn1 P_full=%s\n', mat2str(Pb2,10));
catch ME
    fprintf('qn1 ERRID=%s\n', ME.identifier);
    fprintf('qn1 MSG=%s\n', ME.message);
end
