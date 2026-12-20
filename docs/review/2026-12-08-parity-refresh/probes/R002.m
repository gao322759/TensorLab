% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('dbstop'); h();
    fprintf('@@73:dbstop\tNOERROR\t\n');
catch err
    fprintf('@@73:dbstop\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('edit'); h();
    fprintf('@@76:edit\tNOERROR\t\n');
catch err
    fprintf('@@76:edit\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('openvar'); h();
    fprintf('@@93:openvar\tNOERROR\t\n');
catch err
    fprintf('@@93:openvar\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('profsave'); h();
    fprintf('@@96:profsave\tNOERROR\t\n');
catch err
    fprintf('@@96:profsave\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('more'); h();
    fprintf('@@113:more\tNOERROR\t\n');
catch err
    fprintf('@@113:more\tCAUGHT\t%s\n', err.message);
end
