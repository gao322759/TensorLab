% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('h5writeatt'); h();
    fprintf('@@900020:h5writeatt\tNOERROR\t\n');
catch err
    fprintf('@@900020:h5writeatt\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('histcounts2'); h();
    fprintf('@@900021:histcounts2\tNOERROR\t\n');
catch err
    fprintf('@@900021:histcounts2\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ilu'); h();
    fprintf('@@900022:ilu\tNOERROR\t\n');
catch err
    fprintf('@@900022:ilu\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('insertBefore'); h();
    fprintf('@@900023:insertBefore\tNOERROR\t\n');
catch err
    fprintf('@@900023:insertBefore\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ipermute'); h();
    fprintf('@@900024:ipermute\tNOERROR\t\n');
catch err
    fprintf('@@900024:ipermute\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isdir'); h();
    fprintf('@@900025:isdir\tNOERROR\t\n');
catch err
    fprintf('@@900025:isdir\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isinteger'); h();
    fprintf('@@900026:isinteger\tNOERROR\t\n');
catch err
    fprintf('@@900026:isinteger\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('isordinal'); h();
    fprintf('@@900027:isordinal\tNOERROR\t\n');
catch err
    fprintf('@@900027:isordinal\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('istabular'); h();
    fprintf('@@900028:istabular\tNOERROR\t\n');
catch err
    fprintf('@@900028:istabular\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ldivide'); h();
    fprintf('@@900029:ldivide\tNOERROR\t\n');
catch err
    fprintf('@@900029:ldivide\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('logical'); h();
    fprintf('@@900030:logical\tNOERROR\t\n');
catch err
    fprintf('@@900030:logical\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('matches'); h();
    fprintf('@@900031:matches\tNOERROR\t\n');
catch err
    fprintf('@@900031:matches\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mfilename'); h();
    fprintf('@@900032:mfilename\tNOERROR\t\n');
catch err
    fprintf('@@900032:mfilename\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('movmad'); h();
    fprintf('@@900033:movmad\tNOERROR\t\n');
catch err
    fprintf('@@900033:movmad\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mustBeFinite'); h();
    fprintf('@@900034:mustBeFinite\tNOERROR\t\n');
catch err
    fprintf('@@900034:mustBeFinite\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('mustBeNonzeroLengthText'); h();
    fprintf('@@900035:mustBeNonzeroLengthText\tNOERROR\t\n');
catch err
    fprintf('@@900035:mustBeNonzeroLengthText\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('nargoutchk'); h();
    fprintf('@@900036:nargoutchk\tNOERROR\t\n');
catch err
    fprintf('@@900036:nargoutchk\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('normalize'); h();
    fprintf('@@900037:normalize\tNOERROR\t\n');
catch err
    fprintf('@@900037:normalize\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('ode15i'); h();
    fprintf('@@900038:ode15i\tNOERROR\t\n');
catch err
    fprintf('@@900038:ode15i\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('optimget'); h();
    fprintf('@@900039:optimget\tNOERROR\t\n');
catch err
    fprintf('@@900039:optimget\tCAUGHT\t%s\n', err.message);
end
