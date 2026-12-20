% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('inputdlg'); h();
    fprintf('@@938:inputdlg\tNOERROR\t\n');
catch err
    fprintf('@@938:inputdlg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('inspect'); h();
    fprintf('@@940:inspect\tNOERROR\t\n');
catch err
    fprintf('@@940:inspect\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('listdlg'); h();
    fprintf('@@943:listdlg\tNOERROR\t\n');
catch err
    fprintf('@@943:listdlg\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('menu'); h();
    fprintf('@@946:menu\tNOERROR\t\n');
catch err
    fprintf('@@946:menu\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('questdlg'); h();
    fprintf('@@953:questdlg\tNOERROR\t\n');
catch err
    fprintf('@@953:questdlg\tCAUGHT\t%s\n', err.message);
end
