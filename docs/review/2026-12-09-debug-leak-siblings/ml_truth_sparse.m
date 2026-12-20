% MATLAB R2026a truth for sparse inputs (ASCII only).
exprs = { ...
    'ishermitian(sparse(eye(2)))', ...
    'issymmetric(sparse(eye(2)))', ...
    'bandwidth(sparse(eye(3)))', ...
    'isdiag(sparse(eye(2)))', ...
    'symrcm(sparse(eye(2)))' };
for k = 1:numel(exprs)
    fprintf('CASE=%s\n', exprs{k});
    try
        v = eval(exprs{k});
        fprintf('STATUS=NOERROR\n');
        fprintf('CLASS=[%s]\n', class(v));
        disp(v);
    catch e
        fprintf('STATUS=ERROR\n');
        fprintf('MSG=[%s]\n', e.message);
        fprintf('ID=[%s]\n', e.identifier);
    end
    fprintf('---\n');
end
