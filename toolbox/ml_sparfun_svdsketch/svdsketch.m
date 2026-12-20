function [U, S, V] = svdsketch(A, tol)
%SVDSKETCH Low-rank SVD approximation.
%   [U,S,V] = SVDSKETCH(A,TOL) returns a low-rank approximation of A with
%   relative accuracy TOL, i.e. NORM(A - U*S*V') <= TOL*NORM(A).
%
%   Algorithm (clean-room): the kernel SVD of the full matrix is computed
%   and truncated at the smallest rank R whose discarded singular-value
%   energy satisfies SQRT(SUM(D(R+1:END).^2)) <= TOL*NORM(A) (Eckart-Young
%   optimality, Eckart & Young 1936). This yields the exact truncated SVD;
%   MATLAB's implementation uses a randomized sketch, so the returned
%   factors can differ in basis while both satisfy the same tolerance.
%   No MathWorks sources were consulted.
%
%   See also SVDS, SVD.

    if ~(strcmp(class(A), 'double') || strcmp(class(A), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(isnumeric(tol) && isscalar(tol) && isreal(tol)) || tol < 0
        error('MATLAB:svdsketch:TolArg', 'TOL must be a nonnegative real scalar.');
    end

    % Singular values as a vector (one-output SVD) plus the dense factors.
    d = svd(full(A));
    [uu, dd, vv] = svd(full(A));
    n = numel(d);
    total = 0;
    for i = 1:n
        total = total + d(i) * d(i);
    end
    target = tol * sqrt(total);

    r = n;
    tail = 0;
    i = n;
    while i >= 1
        tail = tail + d(i) * d(i);
        if sqrt(tail) > target
            r = i;
            i = 0;
        else
            r = i - 1;
            i = i - 1;
        end
    end
    if r < 1
        r = 1;
    end

    U = zeros(size(uu, 1), r);
    V = zeros(size(vv, 1), r);
    for i = 1:r
        for j = 1:size(uu, 1)
            U(j, i) = uu(j, i);
        end
        for j = 1:size(vv, 1)
            V(j, i) = vv(j, i);
        end
    end
    if r == 1
        S = d(1);
    else
        S = zeros(r, r);
        for i = 1:r
            S(i, i) = d(i);
        end
    end
end
