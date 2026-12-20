% 单元探针：evalin 读 base
try
    x = 42;
    v = evalin('base', 'x');
    fprintf('P2|evalin-base-read|OK|%s\n', mat2str(v));
catch e
    fprintf('P2|evalin-base-read|ERR|%s\n', e.identifier);
end
disp('DONE');
