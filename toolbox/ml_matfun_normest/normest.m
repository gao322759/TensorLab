function [nrm, count] = normest(S, tol)
%NORMEST Estimate of the 2-norm of a matrix.
%   N = NORMEST(S) estimates the largest singular value of S by the power
%   method applied to S'*S.
%   N = NORMEST(S,TOL) uses relative convergence tolerance TOL (default 1e-6).
%   [N,COUNT] = NORMEST(S,...) also returns the number of power iterations.
%
%   Method: the starting vector is the vector of column 1-norms (which is
%   never orthogonal to the dominant right singular vector of a matrix with
%   nonnegative entries) and each iteration replaces it by S'*S*x, scaled to
%   unit 2-norm; the estimate is sqrt(norm(S'*S*x)) = norm(S*x).
%
%   Reference: N. J. Higham and F. Tisseur, "A block algorithm for matrix
%   1-norm estimation, with an application to 1-norm pseudospectra", SIAM J.
%   Matrix Anal. Appl. 21(4) (2000), 1185-1201, sec. 2 (the scalar power
%   method that NORMEST uses); G. H. Golub and C. F. Van Loan, "Matrix
%   Computations", 4th ed., sec. 10.4 (power iteration for the 2-norm).

    arguments
        S
        tol = 1e-6
    end
    [m, n] = size(S);
    if isempty(tol)
        tol = 1e-6;
    end
    if ~isreal(tol) || numel(tol) ~= 1 || tol < 0
        error('normest:invalidTolerance', 'Tolerance must be a nonnegative scalar.');
    end
    count = 0;
    if m == 0 || n == 0
        nrm = 0;
        return
    end
    if m == 1 || n == 1
        % a vector: the 2-norm is known exactly
        nrm = norm(S);
        return
    end
    x = sum(abs(S), 1)';
    e = norm(x);
    if e == 0
        nrm = 0;
        return
    end
    x = x / e;
    e0 = 0;
    while abs(e - e0) > tol * e
        e0 = e;
        y = S * x;
        x = S' * y;
        nx = norm(x);
        if nx == 0
            break
        end
        x = x / nx;
        e = sqrt(nx);
        count = count + 1;
        if count >= 200
            break
        end
    end
    nrm = e;
end
