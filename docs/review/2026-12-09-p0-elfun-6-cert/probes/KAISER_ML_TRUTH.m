% MATLAB R2026a 侧对照探针（供两条旁证定号 + kaiserord demo 修法基线）
% 注意：全部用显式语句，不用 eval 驱动用例（避免测到 eval 自身行为）

% ---------- K: kaiserord 2 边过渡带（拟用于 demos\signal_toolbox.m:50） ----------
f = [0.2 0.3]; a = [1 0]; dev = [0.01 0.001]; fs = 2;
[n, Wn, beta, ftype] = kaiserord(f, a, dev, fs);
fprintf('K|TWOEDGE|n=%.17g|Wn=%s|beta=%.17g|ftype=%s\n', n, mat2str(Wn, 17), beta, ftype);

try
    [n2, w2, b2, f2] = kaiserord([0 0.2 0.3 1], [1 0], [0.01 0.001], 2);
    fprintf('K|FOUREDGE_NYQ|OK|n=%.17g|wn=%s|beta=%.17g|ftype=%s\n', n2, mat2str(w2, 17), b2, f2);
catch e
    fprintf('K|FOUREDGE_NYQ|ERR|%s\n', e.identifier);
end

% ---------- A: assignin + 同一编译单元内静态引用（MATLAB 侧真值） ----------
try
    assignin('base', 'yy', 1);
    fprintf('A|assignin-then-static-read|OK|yy=%d\n', yy);
catch e
    fprintf('A|assignin-then-static-read|ERR|%s\n', e.identifier);
end

% ---------- B: eval / evalin 花括号索引直接作实参（MATLAB 侧真值） ----------
cc = {'1+1'};
try
    fprintf('B|eval-brace-inline|OK|%d\n', eval(cc{1}));
catch e
    fprintf('B|eval-brace-inline|ERR|%s\n', e.identifier);
end

nm = {'zz'}; zz = 9;
try
    fprintf('B|evalin-brace-inline|OK|%d\n', evalin('base', nm{1}));
catch e
    fprintf('B|evalin-brace-inline|ERR|%s\n', e.identifier);
end

% ---------- 对照：先落变量再 eval（MATLAB / TL 均应 OK） ----------
s12 = cc{1};
fprintf('B|brace-then-var|OK|%d\n', eval(s12));

disp('DONE');
