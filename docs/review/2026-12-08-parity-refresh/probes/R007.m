% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('uisetcolor'); h();
    fprintf('@@986:uisetcolor\tNOERROR\t\n');
catch err
    fprintf('@@986:uisetcolor\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('waitfor'); h();
    fprintf('@@1000:waitfor\tNOERROR\t\n');
catch err
    fprintf('@@1000:waitfor\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('waitforbuttonpress'); h();
    fprintf('@@1001:waitforbuttonpress\tNOERROR\t\n');
catch err
    fprintf('@@1001:waitforbuttonpress\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('winopen'); h();
    fprintf('@@1026:winopen\tNOERROR\t\n');
catch err
    fprintf('@@1026:winopen\tCAUGHT\t%s\n', err.message);
end
