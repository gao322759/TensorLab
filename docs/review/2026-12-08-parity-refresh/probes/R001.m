% parity 2026-12-08 刷新探针：0 参调用（口径见 docs/parity-base-matlab.md §1.5）
try
    h = str2func('audioplayer'); h();
    fprintf('@@11:audioplayer\tNOERROR\t\n');
catch err
    fprintf('@@11:audioplayer\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('audiorecorder'); h();
    fprintf('@@12:audiorecorder\tNOERROR\t\n');
catch err
    fprintf('@@12:audiorecorder\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dbcont'); h();
    fprintf('@@68:dbcont\tNOERROR\t\n');
catch err
    fprintf('@@68:dbcont\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dbquit'); h();
    fprintf('@@71:dbquit\tNOERROR\t\n');
catch err
    fprintf('@@71:dbquit\tCAUGHT\t%s\n', err.message);
end
try
    h = str2func('dbstep'); h();
    fprintf('@@72:dbstep\tNOERROR\t\n');
catch err
    fprintf('@@72:dbstep\tCAUGHT\t%s\n', err.message);
end
