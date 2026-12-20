% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('Inf'); h();
    fprintf('@@900000:Inf\tNOERROR\t\n');
catch err
    fprintf('@@900000:Inf\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('allbetween'); h();
    fprintf('@@900001:allbetween\tNOERROR\t\n');
catch err
    fprintf('@@900001:allbetween\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('asin'); h();
    fprintf('@@900002:asin\tNOERROR\t\n');
catch err
    fprintf('@@900002:asin\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bar'); h();
    fprintf('@@900003:bar\tNOERROR\t\n');
catch err
    fprintf('@@900003:bar\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('bitget'); h();
    fprintf('@@900004:bitget\tNOERROR\t\n');
catch err
    fprintf('@@900004:bitget\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('caldays'); h();
    fprintf('@@900005:caldays\tNOERROR\t\n');
catch err
    fprintf('@@900005:caldays\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cellfun'); h();
    fprintf('@@900006:cellfun\tNOERROR\t\n');
catch err
    fprintf('@@900006:cellfun\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cmdsep'); h();
    fprintf('@@900007:cmdsep\tNOERROR\t\n');
catch err
    fprintf('@@900007:cmdsep\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('contourf'); h();
    fprintf('@@900008:contourf\tNOERROR\t\n');
catch err
    fprintf('@@900008:contourf\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('cotd'); h();
    fprintf('@@900009:cotd\tNOERROR\t\n');
catch err
    fprintf('@@900009:cotd\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dataTipTextRow'); h();
    fprintf('@@900010:dataTipTextRow\tNOERROR\t\n');
catch err
    fprintf('@@900010:dataTipTextRow\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('deal'); h();
    fprintf('@@900011:deal\tNOERROR\t\n');
catch err
    fprintf('@@900011:deal\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('diff'); h();
    fprintf('@@900012:diff\tNOERROR\t\n');
catch err
    fprintf('@@900012:diff\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ellipj'); h();
    fprintf('@@900013:ellipj\tNOERROR\t\n');
catch err
    fprintf('@@900013:ellipj\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('evalc'); h();
    fprintf('@@900014:evalc\tNOERROR\t\n');
catch err
    fprintf('@@900014:evalc\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ferror'); h();
    fprintf('@@900015:ferror\tNOERROR\t\n');
catch err
    fprintf('@@900015:ferror\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('filloutliers'); h();
    fprintf('@@900016:filloutliers\tNOERROR\t\n');
catch err
    fprintf('@@900016:filloutliers\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fminsearch'); h();
    fprintf('@@900017:fminsearch\tNOERROR\t\n');
catch err
    fprintf('@@900017:fminsearch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('fzero'); h();
    fprintf('@@900018:fzero\tNOERROR\t\n');
catch err
    fprintf('@@900018:fzero\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('gobjects'); h();
    fprintf('@@900019:gobjects\tNOERROR\t\n');
catch err
    fprintf('@@900019:gobjects\tCAUGHT\t%s\n', err.message);
end
