function P = pascal(n)
%PASCAL Symmetric Pascal matrix.
%   P = PASCAL(N) returns the N-by-N symmetric Pascal matrix with
%   P(I,J) = NCHOOSEK(I+J-2, I-1). P is symmetric and positive definite.
%
%   Algorithm (clean-room): Pascal triangle recurrence
%   P(I,J) = P(I-1,J) + P(I,J-1) with the first row and column equal to 1.
%   No MathWorks sources were consulted.
%
%   Note: the two-input forms PASCAL(N,1) (upper triangular factor) and
%   PASCAL(N,2) are a documented gap (the kernel cannot dispatch on the
%   number of input arguments).

    if ~(strcmp(class(n), 'double') || strcmp(class(n), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(isscalar(n) && isreal(n) && n >= 0 && n == floor(n))
        error('MATLAB:pascal:InvalidN', 'N must be a nonnegative integer scalar.');
    end

    P = zeros(n, n);
    if n == 1
        P = 1;
        return;
    end
    for i = 1:n
        P(i, 1) = 1;
        P(1, i) = 1;
    end
    for i = 2:n
        for j = 2:n
            P(i, j) = P(i - 1, j) + P(i, j - 1);
        end
    end
end
