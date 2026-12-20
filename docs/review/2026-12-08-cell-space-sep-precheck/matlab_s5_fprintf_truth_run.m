% MATLAB R2026a truth for: (1) s5-case cell/brace juxtaposition (2) fprintf without trailing newline
% ASCII only. Run with: MATLAB.exe -batch "run('<this file>')"
fprintf('@MATLAB_VER %s\n', version);

fprintf('@CASE s5_c1_var_brace\n');
try
    a = 1;
    p = {a {1}};
    fprintf('size=%d %d numel=%d\n', size(p), numel(p));
    for k = 1:numel(p)
        v = p{k};
        fprintf('e%d class=%s\n', k, class(v));
    end
catch err
    fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
end

fprintf('@CASE s5_c2_brace_brace\n');
try
    p = {{1} {2}};
    fprintf('size=%d %d numel=%d\n', size(p), numel(p));
    for k = 1:numel(p)
        v = p{k};
        fprintf('e%d class=%s\n', k, class(v));
    end
catch err
    fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
end

fprintf('@CASE s5_c3_nested_second\n');
try
    p = {1 {2 3}};
    fprintf('size=%d %d numel=%d\n', size(p), numel(p));
    inner = p{2};
    fprintf('inner_size=%d %d\n', size(inner));
catch err
    fprintf('@ERR %s | id=%s\n', err.message, err.identifier);
end

fprintf('@CASE fprintf_no_newline\n');
fprintf('a=%d', 1); fprintf(' b=%d\n', 2);
fprintf('\n@FPRINTF_LINE_END\n');

fprintf('@DONE\n');
