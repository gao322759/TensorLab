% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('type'); h();
    fprintf('@@297:type\tNOERROR\t\n');
catch err
    fprintf('@@297:type\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('gtext'); h();
    fprintf('@@428:gtext\tNOERROR\t\n');
catch err
    fprintf('@@428:gtext\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('printdlg'); h();
    fprintf('@@507:printdlg\tNOERROR\t\n');
catch err
    fprintf('@@507:printdlg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rbbox'); h();
    fprintf('@@516:rbbox\tNOERROR\t\n');
catch err
    fprintf('@@516:rbbox\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rotate3d'); h();
    fprintf('@@534:rotate3d\tNOERROR\t\n');
catch err
    fprintf('@@534:rotate3d\tCAUGHT\t%s\n', err.message);
end
