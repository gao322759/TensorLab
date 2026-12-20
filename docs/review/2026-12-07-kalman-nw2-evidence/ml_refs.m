d = 'C:\Users\admin\AppData\Local\Temp\tl-probe\nw2';
fid = fopen(fullfile(d,'ml_refs_kalman_nw2.txt'), 'w', 'n', 'UTF-8');

% ===== 最小复现（非单位噪声矩阵 G），用于 K51「忽略 B」的判定 =====
fprintf(fid, '=== R1: 最小复现 非单位 G（B=[1 0;0 0.5]）===\n');
try
    sysB = ss([-1 0;0 -2],[1 0;0 0.5],[1 0],[0 0]);
    fprintf(fid, 'size(B)=%s nw=%d\n', mat2str(size(sysB.B)), size(sysB.B,2));
    [kest,L,P] = kalman(sysB, eye(2), 1);
    fprintf(fid, 'L=[%.15g; %.15g]\n', L(1), L(2));
    fprintf(fid, 'P11=%.15g P12=%.15g P22=%.15g\n', P(1,1),P(1,2),P(2,2));
    fprintf(fid, '理论：状态噪声强度=G*QN*G''=%s ⇒ P22 应 = 0.25/4 = 0.0625\n', mat2str(sysB.B*eye(2)*sysB.B'));
    fprintf(fid, 'L 理论 = P*C''/R = [%.15g; %.15g]\n', P*[1 0]'/1);
catch err
    fprintf(fid, 'IDENT: %s\nMSG: %s\n', err.identifier, err.message);
end

% ===== 用例参照（新 setup，nw=2；逐条与 control.json 的 code 对应） =====
sys = ss([-1 0;0 -2],[1 0;0 1],[1 0],[0 0]);
Q = eye(2); R = 1;

cells = {
  'kalman-normal-1',   '[L,P]=kalman(sys,Q,R);'
  'kalman-normal-2',   '[L,P]=kalman(sys,2*Q,1);'
  'kalman-normal-3',   '[L,P]=kalman(ss(-1,1,1,0),1,1);'
  'kalman-boundary-4', '[L,P]=kalman(sys,Q,1);'
  'kalman-boundary-5', '[L,P]=kalman(sys,Q,10);'
  'kalman-abnormal-6', '[L,P]=kalman(sys,Q,0);'
  'kalman-abnormal-7', '[L,P]=kalman([],Q,R);'
};
for k = 1:size(cells,1)
    id = cells{k,1};
    fprintf(fid, '=== %s ===\n', id);
    try
        evalin('base', sprintf('%s', cells{k,2}));      % 原样执行用例代码（2 输出）
        fprintf(fid, 'VERBATIM-2OUT: OK（注意：MATLAB 下 L 是 ss 估计器，不是增益）\n');
    catch err
        fprintf(fid, 'VERBATIM-2OUT IDENT: %s\n', err.identifier);
        fprintf(fid, 'VERBATIM-2OUT MSG: %s\n', err.message);
    end
    % 数值真值：把同一调用改成 3 输出
    code3 = strrep(cells{k,2}, '[L,P]=kalman(', '[kest,L,P]=kalman(');
    try
        clear kest L P
        evalin('base', code3);
        Lv = evalin('base','L'); Pv = evalin('base','P');
        fprintf(fid, 'TRUTH-3OUT: class(L)=%s size(L)=%s size(P)=%s\n', class(Lv), mat2str(size(Lv)), mat2str(size(Pv)));
        if isnumeric(Lv)
            fprintf(fid, 'TRUTH-3OUT L=%s\n', mat2str(Lv, 15));
        end
        if isnumeric(Pv)
            fprintf(fid, 'TRUTH-3OUT P=%s\n', mat2str(Pv, 15));
        end
    catch err
        fprintf(fid, 'TRUTH-3OUT IDENT: %s\n', err.identifier);
        fprintf(fid, 'TRUTH-3OUT MSG: %s\n', err.message);
    end
end
fclose(fid);
disp('done');
