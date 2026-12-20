% MATLAB 真值：brace 内联实参 + assignin 同脚本读回（MATLAB 无静态解析，全部应成功）
c = {'1+1'};
try
    v1 = eval(c{1});
    fprintf('M1|eval-brace-inline|OK|%s\n', mat2str(v1));
catch e
    fprintf('M1|eval-brace-inline|ERR|%s\n', e.identifier);
end

try
    assignin('base', 'y', 1);
    fprintf('M2|assignin-then-static-read|OK|y=%s\n', mat2str(y));
catch e
    fprintf('M2|assignin-then-static-read|ERR|%s\n', e.identifier);
end

names = {'z'};
z = 9;
try
    v3 = evalin('base', names{1});
    fprintf('M3|evalin-brace-inline|OK|%s\n', mat2str(v3));
catch e
    fprintf('M3|evalin-brace-inline|ERR|%s\n', e.identifier);
end
disp('DONE');
