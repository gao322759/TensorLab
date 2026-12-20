% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('brush'); h();
    fprintf('@@121:brush\tNOERROR\t\n');
catch err
    fprintf('@@121:brush\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('linkdata'); h();
    fprintf('@@122:linkdata\tNOERROR\t\n');
catch err
    fprintf('@@122:linkdata\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('py'); h();
    fprintf('@@240:py\tNOERROR\t\n');
catch err
    fprintf('@@240:py\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('java'); h();
    fprintf('@@274:java\tNOERROR\t\n');
catch err
    fprintf('@@274:java\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('perl'); h();
    fprintf('@@291:perl\tNOERROR\t\n');
catch err
    fprintf('@@291:perl\tCAUGHT\t%s\n', err.message);
end
