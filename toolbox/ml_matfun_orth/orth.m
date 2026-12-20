function Q = orth(A, tol)
%ORTH Orthonormal basis for the range of a matrix.
%   Q = ORTH(A) returns an orthonormal basis for the range of A, that is, an
%   m-by-r matrix Q with orthonormal columns spanning the column space of A,
%   where r is the numerical rank of A.
%   Q = ORTH(A,TOL) uses the singular value tolerance TOL; singular values
%   smaller than or equal to TOL are treated as zero.
%
%   Method: Q is the first r columns of the left singular vector matrix of A
%   (Golub & Van Loan, sec. 2.5.5: the SVD exposes an orthonormal basis of the
%   range and of the null space).  The default tolerance is
%   max(size(A))*eps(max(s)), the same rank convention that RANK uses.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed.,
%   Johns Hopkins University Press, 2013, sec. 2.5.5 and 5.5.
%
%   Note: as in MATLAB the sign of the columns is not unique; only the
%   subspace they span is defined.

    arguments
        A
        tol = []
    end
    [m, n] = size(A);
    if m == 0 || n == 0
        Q = zeros(m, 0);
        return
    end
    [U, S, V] = svd(A);
    rmax = min([m n]);
    if isempty(tol)
        tol = max([m n]) * 2.2204460492503131e-16 * norm(A);
    end
    if ~isreal(tol) || numel(tol) ~= 1 || tol < 0
        error('MATLAB:orth:invalidTolerance', ...
              'Tolerance must be a nonnegative scalar.');
    end
    r = 0;
    for k = 1:rmax
        if S(k, k) > tol
            r = r + 1;
        end
    end
    Q = U(:, 1:r);
end
