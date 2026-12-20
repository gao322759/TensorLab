% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('shg'); h();
    fprintf('@@557:shg\tNOERROR\t\n');
catch err
    fprintf('@@557:shg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('web'); h();
    fprintf('@@672:web\tNOERROR\t\n');
catch err
    fprintf('@@672:web\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('clipboard'); h();
    fprintf('@@912:clipboard\tNOERROR\t\n');
catch err
    fprintf('@@912:clipboard\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dragrect'); h();
    fprintf('@@916:dragrect\tNOERROR\t\n');
catch err
    fprintf('@@916:dragrect\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ginput'); h();
    fprintf('@@931:ginput\tNOERROR\t\n');
catch err
    fprintf('@@931:ginput\tCAUGHT\t%s\n', err.message);
end
