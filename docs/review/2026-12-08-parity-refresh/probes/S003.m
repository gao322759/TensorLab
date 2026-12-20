% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('pagetranspose'); h();
    fprintf('@@900040:pagetranspose\tNOERROR\t\n');
catch err
    fprintf('@@900040:pagetranspose\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('pink'); h();
    fprintf('@@900041:pink\tNOERROR\t\n');
catch err
    fprintf('@@900041:pink\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('polyval'); h();
    fprintf('@@900042:polyval\tNOERROR\t\n');
catch err
    fprintf('@@900042:polyval\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('qrinsert'); h();
    fprintf('@@900043:qrinsert\tNOERROR\t\n');
catch err
    fprintf('@@900043:qrinsert\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rcond'); h();
    fprintf('@@900044:rcond\tNOERROR\t\n');
catch err
    fprintf('@@900044:rcond\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('regexptranslate'); h();
    fprintf('@@900045:regexptranslate\tNOERROR\t\n');
catch err
    fprintf('@@900045:regexptranslate\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('rmpath'); h();
    fprintf('@@900046:rmpath\tNOERROR\t\n');
catch err
    fprintf('@@900046:rmpath\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('schur'); h();
    fprintf('@@900047:schur\tNOERROR\t\n');
catch err
    fprintf('@@900047:schur\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('sign'); h();
    fprintf('@@900048:sign\tNOERROR\t\n');
catch err
    fprintf('@@900048:sign\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('spfun'); h();
    fprintf('@@900049:spfun\tNOERROR\t\n');
catch err
    fprintf('@@900049:spfun\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('stackedplot'); h();
    fprintf('@@900050:stackedplot\tNOERROR\t\n');
catch err
    fprintf('@@900050:stackedplot\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('strmatch'); h();
    fprintf('@@900051:strmatch\tNOERROR\t\n');
catch err
    fprintf('@@900051:strmatch\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('substruct'); h();
    fprintf('@@900052:substruct\tNOERROR\t\n');
catch err
    fprintf('@@900052:substruct\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('table2array'); h();
    fprintf('@@900053:table2array\tNOERROR\t\n');
catch err
    fprintf('@@900053:table2array\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('timeit'); h();
    fprintf('@@900054:timeit\tNOERROR\t\n');
catch err
    fprintf('@@900054:timeit\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('triplequad'); h();
    fprintf('@@900055:triplequad\tNOERROR\t\n');
catch err
    fprintf('@@900055:triplequad\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('unique'); h();
    fprintf('@@900056:unique\tNOERROR\t\n');
catch err
    fprintf('@@900056:unique\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('vectorize'); h();
    fprintf('@@900057:vectorize\tNOERROR\t\n');
catch err
    fprintf('@@900057:vectorize\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('winqueryreg'); h();
    fprintf('@@900058:winqueryreg\tNOERROR\t\n');
catch err
    fprintf('@@900058:winqueryreg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('xscale'); h();
    fprintf('@@900059:xscale\tNOERROR\t\n');
catch err
    fprintf('@@900059:xscale\tCAUGHT\t%s\n', err.message);
end
