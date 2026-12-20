function [X, e] = polyeig(A0, A1, A2, A3)
%POLYEIG Eigenvalues and eigenvectors of a polynomial eigenvalue problem.
%   [X,E] = POLYEIG(A0,A1,A2) solves
%       (A0 + A1*lambda + A2*lambda^2) * x = 0
%   and returns the eigenvalues in the column vector E and the eigenvectors in
%   the n-by-n*p matrix X; X(:,k) belongs to E(k).  X = POLYEIG(...) is the
%   first output of this build, see the note below.
%
%   Method: the problem is linearized with the companion matrix of the
%   polynomial with matrix coefficients,
%       C = [ -A2\A1  -A2\A0 ; I  0 ]   (quadratic case)
%       C = -A1\A0                      (linear case)
%   whose eigenvalues are the eigenvalues of the polynomial and whose
%   eigenvectors carry the eigenvector in their leading n components
%   (Gohberg-Lancaster-Rodman companion form); the kernel EIG supplies the
%   eigenpairs.  A single coefficient reduces the call to EIG(A0).
%
%   Reference: I. Gohberg, P. Lancaster, L. Rodman, "Matrix Polynomials",
%   Academic Press, 1982, ch. 1 (companion linearization); F. Tisseur and
%   K. Meerbergen, "The quadratic eigenvalue problem", SIAM Review 43 (2001)
%   235-286; G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed.,
%   sec. 7.7.
%
%   Differences from MATLAB:
%   1. A single-output call returns X instead of E, because a function of this
%      build cannot read NARGOUT.  Use [X,E] = POLYEIG(...).
%   2. The eigenvectors are normalized to unit 2-norm columns; MATLAB uses the
%      same normalization for degree two or more and the EIG normalization for
%      a linear problem, and an eigenvector is only defined up to a scalar
%      factor anyway.
%   3. At most three coefficient matrices are accepted: this build has no
%      usable VARARGIN and cannot index a cell built from the argument list, so
%      the linear and quadratic cases are written out explicitly (a documented
%      subset of MATLAB's arbitrary degree).  A singular leading coefficient
%      raises POLYEIG:SINGULARLEADING instead of returning infinite
%      eigenvalues.

    arguments
        A0
        A1 = []
        A2 = []
        A3 = []
    end
    n = size(A0, 1);
    X = zeros(n, 1);
    e = zeros(n, 1);
    if numel(A3) > 0
        error('polyeig:tooManyCoefficients', ...
              'At most three coefficient matrices are supported by this build.');
    end
    if size(A0, 2) ~= n
        error('MATLAB:polyeig:invalidInput', ...
              'All coefficient matrices must be square matrices of the same size.');
    end
    if numel(A1) > 0
        [X, e] = pl_comp(A0, A1, A2, n);
    else
        [V, D] = eig(A0);
        for i = 1:n
            e(i) = D(i, i);
        end
        X = V;
    end
end

function [X, e] = pl_comp(A0, A1, A2, n)
%PL_COMP Companion linearization of a linear or quadratic matrix polynomial.
    if numel(A2) > 0
        if size(A1, 1) ~= n || size(A1, 2) ~= n || size(A2, 1) ~= n || size(A2, 2) ~= n
            error('MATLAB:polyeig:invalidInput', ...
                  'All coefficient matrices must be square matrices of the same size.');
        end
        if ~(rcond(A2) > 0)
            error('polyeig:singularLeading', ...
                  'The leading coefficient matrix is singular: the eigenvalue problem has infinite eigenvalues.');
        end
        M = zeros(2 * n, 2 * n);
        M(1:n, 1:n) = -(A2 \ A1);
        M(1:n, n + 1:2 * n) = -(A2 \ A0);
        for r = 1:n
            M(n + r, r) = 1;
        end
    else
        if size(A1, 1) ~= n || size(A1, 2) ~= n
            error('MATLAB:polyeig:invalidInput', ...
                  'All coefficient matrices must be square matrices of the same size.');
        end
        if ~(rcond(A1) > 0)
            error('polyeig:singularLeading', ...
                  'The leading coefficient matrix is singular: the eigenvalue problem has infinite eigenvalues.');
        end
        M = -(A1 \ A0);
    end
    [Vc, Dc] = eig(M);
    nd = size(M, 1);
    e = zeros(nd, 1);
    for i = 1:nd
        e(i) = Dc(i, i);
    end
    X = zeros(n, nd);
    for i = 1:nd
        nrm = 0;
        for r = 1:n
            nrm = nrm + abs(Vc(r, i)) ^ 2;
        end
        nrm = sqrt(nrm) + 1e-300;
        for r = 1:n
            X(r, i) = Vc(r, i) / nrm;
        end
    end
end
