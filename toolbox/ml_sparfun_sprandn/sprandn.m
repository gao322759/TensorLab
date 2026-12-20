function S = sprandn(m, n, d)
%SPRANDN Sparse normally distributed random matrix.
%   S = SPRANDN(M,N,D) returns an M-by-N sparse matrix in which each
%   element is nonzero with probability D, and the nonzero values are
%   drawn from the standard normal distribution. D = 0 gives an all-zero
%   matrix and D = 1 a fully dense one.
%
%   Algorithm (clean-room): Bernoulli selection of the sparsity pattern
%   followed by standard normal deviates from the kernel random number
%   generator. No MathWorks sources were consulted.

    if ~(isnumeric(m) && isscalar(m) && isreal(m)) || ~(isnumeric(n) && isscalar(n) && isreal(n))
        error('MATLAB:sprandn:SizeArg', 'M and N must be real integer scalars.');
    end
    if ~(isnumeric(d) && isscalar(d) && isreal(d)) || d < 0 || d > 1
        error('MATLAB:sprandn:DensityArg', 'D must be a real scalar between 0 and 1.');
    end

    m = round(m);
    n = round(n);
    S = sparse(m, n);
    if d == 0
        return;
    end
    A = zeros(m, n);
    for i = 1:m
        for j = 1:n
            if d == 1 || rand() < d
                A(i, j) = randn();
            end
        end
    end
    S = sparse(A);
end
