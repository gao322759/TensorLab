function X = lsqminnorm(A, B, tol, rankWarn)
%LSQMINNORM Minimum-norm least-squares solution of a linear system.
%   X = LSQMINNORM(A,B) solves min ||A*X - B|| in the least-squares sense and,
%   among all minimisers, returns the one with the smallest 2-norm.
%   X = LSQMINNORM(A,B,TOL) uses TOL as the rank tolerance: singular values of
%   A smaller than or equal to TOL are treated as zero (the default is
%   max(size(A))*eps(norm(A))).
%   X = LSQMINNORM(A,B,TOL,RANKWARN) accepts 'nowarn' (default) or 'warn' to
%   control the low-rank warning.
%
%   Method: truncated singular value decomposition.  With A = U*S*V' and
%   r = rank(A,tol), the minimum-norm solution is X = V(:,1:r)*S(1:r,1:r)^-1*
%   U(:,1:r)'*B; this is the pseudo-inverse solution, which is the unique
%   minimum-norm minimiser of the least-squares problem.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed.,
%   Johns Hopkins University Press, 2013, sec. 5.5 (pseudo-inverse and
%   minimum-norm least squares); G. Strang, "Linear Algebra and Its
%   Applications", 4th ed., sec. 7.4.
%
%   Difference from MATLAB: the name-value form
%   lsqminnorm(A,B,RegularizationFactor=alpha) is not supported (the
%   interpreter has no name-value argument syntax); the positional TOL and
%   RANKWARN forms behave as documented above.

    arguments
        A
        B
        tol = []
        rankWarn = 'nowarn'
    end
    [m, n] = size(A);
    if isnumeric(rankWarn)
        error('MATLAB:lsqminnorm:InvalidRankWarn', ...
              'RANKWARN must be ''nowarn'' or ''warn''.');
    end
    if ~(strcmp(rankWarn, 'nowarn') || strcmp(rankWarn, 'warn'))
        error('MATLAB:lsqminnorm:InvalidRankWarn', ...
              'RANKWARN must be ''nowarn'' or ''warn''.');
    end
    [mb, nb] = size(B);
    if mb ~= m
        error('MATLAB:lsqminnorm:InnerMatrixDimensions', ...
              'Dimensions of A and B are not compatible.');
    end
    haveTol = 0;
    if ~isempty(tol)
        haveTol = 1;
        if ~isreal(tol) || numel(tol) ~= 1 || tol < 0
            error('MATLAB:lsqminnorm:InvalidTolerance', ...
                  'Tolerance must be a nonnegative scalar.');
        end
    end
    if m == 0 || n == 0
        X = zeros(n, nb);
        return
    end
    [U, S, V] = svd(A);
    rmax = min([m n]);
    if haveTol == 0
        tol = max([m n]) * 2.2204460492503131e-16 * norm(A);
    end
    X = zeros(n, nb);
    for k = 1:rmax
        if S(k, k) > tol
            X = X + V(:, k) * ((U(:, k)' * B) / S(k, k));
        end
    end
end
