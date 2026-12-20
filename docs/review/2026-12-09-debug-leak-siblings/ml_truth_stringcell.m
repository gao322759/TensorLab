% MATLAB R2026a truth for the 11 acceptance cells that were NOT covered by
% ml_truth_debugleak.m (that script only measured bandwidth("a") / bandwidth({1}) among the
% string/cell variants). ASCII only: no non-ASCII literals in this file.
% Purpose: give every acceptance cell a real MATLAB source instead of an inference.
% Prints, per call, the RAW result rather than a verdict:
%   STATUS=NOERROR + CLASS/SIZE/VALUE  (so "MATLAB returns a value of class X" is visible)
%   STATUS=ERROR   + ID/MSG            (so identifier + wording are visible)
% Gate (Leader 05:36): if any cell comes back NOERROR, the pre-existing "should error with
% class name" ruler is WRONG and its form must be rewritten -- that needs USER approval.
exprs = { ...
    'ishermitian("a")', ...
    'ishermitian({1})', ...
    'issymmetric("a")', ...
    'issymmetric({1})', ...
    'symrcm("a")', ...
    'symrcm({1})', ...
    'isdiag("a")', ...
    'isdiag({1})', ...
    'cross("a","b")', ...
    'cross({1},{2})', ...
    'dot(struct(''a'',1),2)' };
for k = 1:numel(exprs)
    fprintf('CASE=%s\n', exprs{k});
    try
        r = eval(exprs{k});
        fprintf('STATUS=NOERROR\n');
        fprintf('CLASS=[%s]\n', class(r));
        fprintf('SIZE=[%s]\n', mat2str(size(r)));
        % VALUE via mat2str so a char/string result is printed quoted and unambiguous.
        try
            fprintf('VALUE=[%s]\n', mat2str(r));
        catch e2
            fprintf('VALUE=[<mat2str failed: %s>]\n', e2.message);
        end
    catch e
        fprintf('STATUS=ERROR\n');
        fprintf('ID=[%s]\n', e.identifier);
        fprintf('MSG=[%s]\n', e.message);
    end
    fprintf('---\n');
end
version
