% Arity of user-defined local functions: too many inputs / too few inputs.
try
    y=f_plain(1,2);
    fprintf('T12 userfn_2args NO_ERROR\n');
catch err
    fprintf('T12 userfn_2args ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=f_plain();
    fprintf('T13 userfn_0args NO_ERROR\n');
catch err
    fprintf('T13 userfn_0args ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=f_argsblk();
    fprintf('T14 argsblk_0args NO_ERROR\n');
catch err
    fprintf('T14 argsblk_0args ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=f_argsblk(1,2);
    fprintf('T15 argsblk_2args NO_ERROR\n');
catch err
    fprintf('T15 argsblk_2args ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
fprintf('ARGC_LOCALFN_DONE\n');

function y=f_plain(x)
y=x;
end

function y=f_argsblk(x)
arguments
    x
end
y=x;
end
