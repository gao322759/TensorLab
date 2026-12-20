d = 'C:\Users\admin\AppData\Local\Temp\tl-probe\nw2';
fid = fopen(fullfile(d,'ml_nw2_result.txt'), 'w', 'n', 'UTF-8');

% 1) nw=2 模型是否被 MATLAB 接受，且 QN=eye(2) 合法
fprintf(fid, '=== A: nw=2 + QN=eye(2), R=1 ===\n');
try
    sys2 = ss([-1 0;0 -2],[1 0;0 1],[1 0],[0 0]);
    fprintf(fid, 'size(B)=%s size(D)=%s nw=%d\n', mat2str(size(sys2.B)), mat2str(size(sys2.D)), size(sys2.B,2));
    [kest,L,P] = kalman(sys2, eye(2), 1);
    fprintf(fid, 'nargout_L_size=%s nargout_P_size=%s\n', mat2str(size(L)), mat2str(size(P)));
    fprintf(fid, 'L=[%.15g; %.15g]\n', L(1), L(2));
    fprintf(fid, 'P=[%.15g %.15g; %.15g %.15g]\n', P(1,1),P(1,2),P(2,1),P(2,2));
    fprintf(fid, 'kest_class=%s\n', class(kest));
catch err
    fprintf(fid, 'IDENT: %s\n', err.identifier);
    fprintf(fid, 'MSG: %s\n', err.message);
end

% 2) Q 缩放：2*Q, R=1
fprintf(fid, '=== B: nw=2 + QN=2*eye(2), R=1 ===\n');
try
    sys2 = ss([-1 0;0 -2],[1 0;0 1],[1 0],[0 0]);
    [kest,L,P] = kalman(sys2, 2*eye(2), 1);
    fprintf(fid, 'L=[%.15g; %.15g]\n', L(1), L(2));
    fprintf(fid, 'P=[%.15g %.15g; %.15g %.15g]\n', P(1,1),P(1,2),P(2,1),P(2,2));
catch err
    fprintf(fid, 'IDENT: %s\n', err.identifier);
    fprintf(fid, 'MSG: %s\n', err.message);
end

% 3) R=10
fprintf(fid, '=== C: nw=2 + QN=eye(2), R=10 ===\n');
try
    sys2 = ss([-1 0;0 -2],[1 0;0 1],[1 0],[0 0]);
    [kest,L,P] = kalman(sys2, eye(2), 10);
    fprintf(fid, 'L=[%.15g; %.15g]\n', L(1), L(2));
    fprintf(fid, 'P=[%.15g %.15g; %.15g %.15g]\n', P(1,1),P(1,2),P(2,1),P(2,2));
catch err
    fprintf(fid, 'IDENT: %s\n', err.identifier);
    fprintf(fid, 'MSG: %s\n', err.message);
end

% 4) abnormal: R=0
fprintf(fid, '=== D: nw=2 + R=0 ===\n');
try
    sys2 = ss([-1 0;0 -2],[1 0;0 1],[1 0],[0 0]);
    [kest,L,P] = kalman(sys2, eye(2), 0);
    fprintf(fid, 'OK L1=%.15g\n', L(1));
catch err
    fprintf(fid, 'IDENT: %s\n', err.identifier);
    fprintf(fid, 'MSG: %s\n', err.message);
end

% 5) 旧模型（nw=1）+ Q=eye(2)：确认 MATLAB 拒绝（假 PASS 的来源）
fprintf(fid, '=== E: nw=1 + QN=eye(2)（旧 normal-1 的调用） ===\n');
try
    sys1 = ss([-1 0;0 -2],[1;1],[1 0],0);
    fprintf(fid, 'nw=%d\n', size(sys1.B,2));
    [kest,L,P] = kalman(sys1, eye(2), 1);
    fprintf(fid, 'OK L1=%.15g\n', L(1));
catch err
    fprintf(fid, 'IDENT: %s\n', err.identifier);
    fprintf(fid, 'MSG: %s\n', err.message);
end

% 6) 2*Q 在 nw=1 下（旧 normal-2 的调用）
fprintf(fid, '=== F: nw=1 + QN=2*eye(2)（旧 normal-2 的调用） ===\n');
try
    sys1 = ss([-1 0;0 -2],[1;1],[1 0],0);
    [kest,L,P] = kalman(sys1, 2*eye(2), 1);
    fprintf(fid, 'OK L1=%.15g\n', L(1));
catch err
    fprintf(fid, 'IDENT: %s\n', err.identifier);
    fprintf(fid, 'MSG: %s\n', err.message);
end

% 7) nw=1 下合法写法（QN 标量），供对照：连续时间 L 与 P 的关系
fprintf(fid, '=== G: nw=1 + QN=1（标量，合法），R=1 ===\n');
try
    sys1 = ss([-1 0;0 -2],[1;1],[1 0],0);
    [kest,L,P] = kalman(sys1, 1, 1);
    fprintf(fid, 'L=[%.15g; %.15g]\n', L(1), L(2));
    fprintf(fid, 'P=[%.15g %.15g; %.15g %.15g]\n', P(1,1),P(1,2),P(2,1),P(2,2));
    fprintf(fid, 'P*C''/R = [%.15g; %.15g]（连续增益应等于此）\n', (P*[1 0]'/1));
catch err
    fprintf(fid, 'IDENT: %s\n', err.identifier);
    fprintf(fid, 'MSG: %s\n', err.message);
end

fclose(fid);
disp('done');
