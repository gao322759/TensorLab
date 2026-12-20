% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('quit'); h();
    fprintf('@@293:quit\tNOERROR\t\n');
catch err
    fprintf('@@293:quit\tCAUGHT\t%s\n', err.message);
end
