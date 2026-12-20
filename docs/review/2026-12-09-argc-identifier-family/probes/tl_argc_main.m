% TL side: arity-family identifier matrix (read-only evidence; no implementation change).
try
    y=acot(1,2);
    fprintf('T01 acot_2args NO_ERROR\n');
catch err
    fprintf('T01 acot_2args ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=asec(1,2);
    fprintf('T02 asec_2args NO_ERROR\n');
catch err
    fprintf('T02 asec_2args ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=atan2d(1);
    fprintf('T03 atan2d_1arg NO_ERROR\n');
catch err
    fprintf('T03 atan2d_1arg ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=acot();
    fprintf('T04 acot_0args NO_ERROR\n');
catch err
    fprintf('T04 acot_0args ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=sum();
    fprintf('T05 sum_0args NO_ERROR\n');
catch err
    fprintf('T05 sum_0args ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    y=filesep(1);
    fprintf('T06 filesep_1arg NO_ERROR\n');
catch err
    fprintf('T06 filesep_1arg ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    [a,b]=sin(1);
    fprintf('T07 sin_2outs NO_ERROR\n');
catch err
    fprintf('T07 sin_2outs ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    [a,b]=acot(1);
    fprintf('T08 acot_2outs NO_ERROR\n');
catch err
    fprintf('T08 acot_2outs ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    f=@() 1;
    y=f(1);
    fprintf('T09 anon0_call1 NO_ERROR\n');
catch err
    fprintf('T09 anon0_call1 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    g=@(x) x;
    y=g(1,2);
    fprintf('T10 anon1_call2 NO_ERROR\n');
catch err
    fprintf('T10 anon1_call2 ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
try
    error('MATLAB:maxrhs','probe-passthrough');
    fprintf('T11 error_passthrough NO_ERROR\n');
catch err
    fprintf('T11 error_passthrough ERRID=%s ERRMSG=%s\n', err.identifier, err.message);
end
fprintf('TL_ARGC_MAIN_DONE\n');
