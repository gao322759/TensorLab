function s = svds(A, k)
%SVDS Largest singular values of a matrix.
%   S = SVDS(A,K) returns a column vector of the K largest singular values
%   of A, in descending order.
%
%   Algorithm (clean-room): the kernel's dense singular value
%   decomposition is applied to the full matrix and the K largest values
%   are returned (exact for the requested subset). For very large sparse
%   inputs a Krylov/Lanczos subspace iteration would be used instead; that
%   variant is a documented gap, as are the optional sigma/'smallest'
%   selectors and the tolerance/max-iteration name-value options.
%
%   See also SVD.

    if ~(strcmp(class(A), 'double') || strcmp(class(A), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(isnumeric(k) && isscalar(k) && isreal(k)) || k < 1 || k ~= floor(k)
        error('MATLAB:svds:KArg', 'K must be a positive integer scalar.');
    end

    d = svd(full(A));
    n = numel(d);
    if k > n
        k = n;
    end
    if k == 1
        s = d(1);
    else
        s = zeros(k, 1);
        for i = 1:k
            s(i, 1) = d(i);
        end
    end
end
