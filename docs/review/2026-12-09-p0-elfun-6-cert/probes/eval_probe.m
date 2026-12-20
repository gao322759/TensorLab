% eval / evalin / assignin 三函数探针（run 路径与 MATLAB 真值共用同一 body）
% 每行格式：P<k>|<tag>|OK|<值> 或 P<k>|<tag>|ERR|<identifier>
try
    v1 = eval('1+1');
    fprintf('P1|eval-literal|OK|%s\n', mat2str(v1));
catch e
    fprintf('P1|eval-literal|ERR|%s\n', e.identifier);
end

x = 42;
try
    v2 = evalin('base', 'x');
    fprintf('P2|evalin-base-read|OK|%s\n', mat2str(v2));
catch e
    fprintf('P2|evalin-base-read|ERR|%s\n', e.identifier);
end

try
    assignin('base', 'y', 1);
    fprintf('P3|assignin-base-write|OK|y=%s\n', mat2str(y));
catch e
    fprintf('P3|assignin-base-write|ERR|%s\n', e.identifier);
end

try
    v4 = eval('x + 1');
    fprintf('P4|eval-sees-var|OK|%s\n', mat2str(v4));
catch e
    fprintf('P4|eval-sees-var|ERR|%s\n', e.identifier);
end
disp('DONE');
