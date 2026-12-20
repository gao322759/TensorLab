d = 'C:\Users\admin\AppData\Local\Temp\tl-probe\nw2';
fid = fopen(fullfile(d,'ml_nw2_conv.txt'), 'w', 'n', 'UTF-8');
sys2 = ss([-1 0;0 -2],[1 0;0 1],[1 0],[0 0]);

% 1) 用户/项目写法：[L,P]=kalman(...) 在 MATLAB 里得到什么
try
    [L,P] = kalman(sys2, eye(2), 1);
    fprintf(fid, '2-output: class(L)=%s size(L)=%s | class(P)=%s size(P)=%s\n', ...
        class(L), mat2str(size(L)), class(P), mat2str(size(P)));
catch err
    fprintf(fid, '2-output IDENT: %s\n2-output MSG: %s\n', err.identifier, err.message);
end

% 2) MATLAB 正确取数值的做法（3 输出）
[kest,L3,P3] = kalman(sys2, eye(2), 1);
fprintf(fid, '3-output: class(kest)=%s size(L3)=%s size(P3)=%s\n', class(kest), mat2str(size(L3)), mat2str(size(P3)));
fprintf(fid, '3-output L=[%.15g; %.15g]\n', L3(1), L3(2));
fprintf(fid, '3-output P=[%.15g %.15g; %.15g %.15g]\n', P3(1,1),P3(1,2),P3(2,1),P3(2,2));

% 3) 连续时间增益关系：L 应等于 P*C''/R
fprintf(fid, 'P*C''''/R = [%.15g; %.15g]  (应与 3-output L 一致)\n', P3*[1 0]'/1);
fclose(fid);
disp('done');
