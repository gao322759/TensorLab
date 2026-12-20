% sparse acceptance matrix probe (R2026a): 5 structure functions x 12 input classes
names  = {'ishermitian','issymmetric','bandwidth','symrcm','isdiag'};
fns    = {@(x) ishermitian(x), @(x) issymmetric(x), @(x) bandwidth(x), @(x) symrcm(x), @(x) isdiag(x)};
inames = {'double_eye2','single_eye2','logical_eye2','sparse_eye2','sparse_eye3','sparse_zeros2','sparse_logical_eye2','int8_eye2','char_ab','string_ab','cell_1x2','complex_eye2'};
xs     = {eye(2), single(eye(2)), logical(eye(2)), sparse(eye(2)), sparse(eye(3)), sparse(2,2), sparse(logical(eye(2))), int8(eye(2)), 'ab', "ab", {1,2}, complex(eye(2))};
for i = 1:numel(names)
    for j = 1:numel(xs)
        try
            v = fns{i}(xs{j});
            s = strtrim(sprintf('%.17g ', v));
            fprintf('%s|%s|OK|class=%s|sparse=%d|val=%s\n', names{i}, inames{j}, class(v), issparse(v), s);
        catch e
            fprintf('%s|%s|ERR|%s\n', names{i}, inames{j}, e.identifier);
        end
    end
end
fprintf('MATLAB_VERSION=%s\n', version);
