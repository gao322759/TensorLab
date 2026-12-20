% TL 侧对应 probe（与 eval_truth.m 同 body 的 TL 可运行版：M2 拆两段以暴露静态解析差异）
c = {'1+1'};
try
    v1 = eval(c{1});
    fprintf('M1|eval-brace-inline|OK|%s\n', mat2str(v1));
catch e
    fprintf('M1|eval-brace-inline|ERR|%s\n', e.identifier);
end

try
    assignin('base', 'y', 1);
    fprintf('M2a|assignin-call|OK\n');
catch e
    fprintf('M2a|assignin-call|ERR|%s\n', e.identifier);
end

try
    v3 = evalin('base', 'y');
    fprintf('M2b|evalin-readback|OK|%s\n', mat2str(v3));
catch e
    fprintf('M2b|evalin-readback|ERR|%s\n', e.identifier);
end

names = {'z'};
z = 9;
try
    v4 = evalin('base', names{1});
    fprintf('M3|evalin-brace-inline|OK|%s\n', mat2str(v4));
catch e
    fprintf('M3|evalin-brace-inline|ERR|%s\n', e.identifier);
end
disp('DONE');
