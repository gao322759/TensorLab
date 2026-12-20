% 单元探针：assignin 写 base（只验写入调用本身，不读 y，避免静态解析把整脚本判死）
try
    assignin('base', 'y', 1);
    fprintf('P3|assignin-base-write|OK\n');
catch e
    fprintf('P3|assignin-base-write|ERR|%s\n', e.identifier);
end
disp('DONE');
