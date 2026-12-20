function p = symamd(S)
%SYMAMD Symmetric approximate minimum degree permutation.
%   P = SYMAMD(S) returns a permutation vector P for the symmetric matrix
%   S such that S(P,P) tends to have a sparser Cholesky factor. The
%   ordering uses the minimum-degree heuristic on the symmetrized pattern.
%
%   Algorithm (clean-room): classical minimum-degree ordering with
%   symbolic elimination and fill-in, applied to the pattern of
%   S + S' (Tinney & Walker 1967; Amestoy, Davis & Duff 1996 for the AMD
%   family). Tie-breaking may differ from MATLAB, which returns the same
%   kind of valid permutation. No MathWorks sources were consulted.
%
%   See also COLAMD, COLPERM.

    if ~(strcmp(class(S), 'double') || strcmp(class(S), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if size(S, 1) ~= size(S, 2)
        error('MATLAB:symamd:Square', 'Matrix must be square.');
    end

    n = size(S, 1);
    A = full(S) ~= 0;
    B = zeros(n, n);
    for i = 1:n
        B(i, i) = 1;
        for j = 1:n
            if A(i, j) ~= 0 || A(j, i) ~= 0
                B(i, j) = 1;
            end
        end
    end

    removed = zeros(1, n + 1);
    p = zeros(n, 1);
    for k = 1:n
        best = 0;
        bestd = 1e18;
        for i = 1:n
            if removed(i) == 0
                dg = 0;
                for j = 1:n
                    if removed(j) == 0 && B(i, j) ~= 0
                        dg = dg + 1;
                    end
                end
                if dg < bestd
                    bestd = dg;
                    best = i;
                end
            end
        end
        p(k, 1) = best;
        removed(best) = 1;
        for i = 1:n
            if removed(i) == 0 && B(best, i) ~= 0
                for j = 1:n
                    if removed(j) == 0 && B(best, j) ~= 0
                        B(i, j) = 1;
                    end
                end
            end
        end
    end
end
