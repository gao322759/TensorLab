% assignin 写入是否真落进 base（run 路径用动态读回，绕过编译期静态解析）
try
    assignin('base', 'y', 7);
    fprintf('Q1|assignin-call|OK\n');
catch e
    fprintf('Q1|assignin-call|ERR|%s\n', e.identifier);
end

try
    v = evalin('base', 'y');
    fprintf('Q2|evalin-readback|OK|%s\n', mat2str(v));
catch e
    fprintf('Q2|evalin-readback|ERR|%s\n', e.identifier);
end

try
    z = y;
    fprintf('Q3|static-read-var|OK|%s\n', mat2str(z));
catch e
    fprintf('Q3|static-read-var|ERR|%s\n', e.identifier);
end
disp('DONE');
