function V = vander(v)
%VANDER Vandermonde matrix.
%   V = VANDER(V) returns the N-by-N matrix whose columns are powers of the
%   vector V, with A(I,J) = V(I)^(N-J). V may be a row or column vector of
%   length N.
%
%   Algorithm (clean-room): direct definition (classical Vandermonde
%   matrix). No MathWorks sources were consulted.

    if ~(strcmp(class(v), 'double') || strcmp(class(v), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    n = numel(v);
    V = zeros(n, n);
    for i = 1:n
        for j = 1:n
            V(i, j) = v(i) ^ (n - j);
        end
    end
end
