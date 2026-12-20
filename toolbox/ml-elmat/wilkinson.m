function W = wilkinson(n)
%WILKINSON Wilkinson eigenvalue test matrix.
%   W = WILKINSON(N) returns the N-by-N symmetric tridiagonal matrix with
%   diagonal entries ABS(I-(N+1)/2) and off-diagonal entries 1. Its
%   eigenvalues are nearly, but not perfectly, equal in magnitude, which
%   makes it a classical test matrix for symmetric eigenvalue solvers.
%
%   Algorithm (clean-room): matrix definition from the classical
%   numerical-analysis literature (Wilkinson's test matrix). No MathWorks
%   sources were consulted.

    if ~(strcmp(class(n), 'double') || strcmp(class(n), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(isscalar(n) && isreal(n) && n >= 1 && n == floor(n))
        error('MATLAB:wilkinson:InvalidN', 'N must be a positive integer scalar.');
    end

    W = zeros(n, n);
    if n == 1
        W = 0;
        return;
    end
    c = (n + 1) / 2;
    for i = 1:n
        W(i, i) = abs(i - c);
    end
    for i = 1:n-1
        W(i, i + 1) = 1;
        W(i + 1, i) = 1;
    end
end
