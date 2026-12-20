function X = pagelsqminnorm(A, B, tol)
%PAGELSQMINNORM Page-wise minimum-norm least-squares solution.
%   X = PAGELSQMINNORM(A,B) solves min ||A(:,:,k)*x - B(:,:,k)|| in the
%   least-squares sense for every page k and returns the minimum-norm
%   solutions stacked as X(:,:,k).
%   X = PAGELSQMINNORM(A,B,TOL) uses the rank tolerance TOL (a scalar, or one
%   entry per page).
%
%   Method: every page is handed to LSQMINNORM, which uses a truncated
%   singular value decomposition (the pseudo-inverse solution is the unique
%   minimum-norm least-squares solution).
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed.,
%   sec. 5.5; this is the page-wise form of the MATLAB R2024a PAGELSQMINNORM.
%
%   Difference from MATLAB: the name-value form
%   pagelsqminnorm(A,B,RegularizationFactor=alpha) is not supported (the
%   interpreter has no name-value argument syntax).

    arguments
        A
        B
        tol = []
    end
    sa = size(A);
    sb = size(B);
    if numel(sa) < 2
        sa = [sa, 1];
    end
    if numel(sb) < 2
        sb = [sb, 1];
    end
    m = sa(1);
    na = sa(2);
    nb = sb(2);
    if sb(1) ~= m
        error('MATLAB:pagelsqminnorm:dimensionMismatch', ...
              'A and B must have the same number of rows in every page.');
    end
    is3 = ndims(A) > 2 || ndims(B) > 2;
    np = 1;
    if is3
        np = round(numel(A) / max(1, m * na));
    end
    if round(numel(B) / max(1, m * nb)) ~= np
        error('MATLAB:pagelsqminnorm:pageMismatch', ...
              'A and B must have the same number of pages.');
    end
    haveTol = ~isempty(tol);
    X = 0;
    for k = 1:np
        if is3
            Ak = A(:, :, k);
            Bk = B(:, :, k);
        else
            Ak = A;
            Bk = B;
        end
        if haveTol
            if numel(tol) > 1
                if numel(tol) ~= np
                    error('MATLAB:pagelsqminnorm:toleranceMismatch', ...
                          'TOL must be a scalar or have one entry per page.');
                end
                tk = tol(k);
            else
                tk = tol;
            end
            Xk = lsqminnorm(Ak, Bk, tk);
        else
            Xk = lsqminnorm(Ak, Bk);
        end
        if k == 1
            X = Xk;
        else
            X = cat(3, X, Xk);
        end
    end
    if is3
        X = reshape(X, na, nb, np);
    end
end
