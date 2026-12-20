function S = sprandsym(n, d)
%SPRANDSYM Sparse symmetric random matrix.
%   S = SPRANDSYM(N,D) returns an N-by-N sparse symmetric matrix in which
%   each element of the upper triangle (including the diagonal) is nonzero
%   with probability D, with standard normal nonzero values, mirrored to
%   the lower triangle. D = 0 gives the zero matrix and D = 1 a fully
%   dense symmetric matrix.
%
%   Algorithm (clean-room): Bernoulli selection of the upper-triangular
%   sparsity pattern with standard normal deviates and symmetric mirroring.
%   The positive-definite RANDSTREAM form is a documented gap. No
%   MathWorks sources were consulted.

    if ~(isnumeric(n) && isscalar(n) && isreal(n)) || n < 1
        error('MATLAB:sprandsym:SizeArg', 'N must be a positive real integer scalar.');
    end
    if ~(isnumeric(d) && isscalar(d) && isreal(d)) || d < 0 || d > 1
        error('MATLAB:sprandsym:DensityArg', 'D must be a real scalar between 0 and 1.');
    end

    n = round(n);
    A = zeros(n, n);
    for i = 1:n
        for j = i:n
            if d == 1 || rand() < d
                A(i, j) = randn();
            end
        end
    end
    for i = 1:n
        for j = i+1:n
            A(j, i) = A(i, j);
        end
    end
    S = sparse(A);
end
