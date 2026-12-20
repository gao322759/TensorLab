% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('exit'); h();
    fprintf('@@270:exit\tNOERROR\t\n');
catch err
    fprintf('@@270:exit\tCAUGHT\t%s\n', err.message);
end
