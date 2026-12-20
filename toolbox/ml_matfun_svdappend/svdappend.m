function [U2, S2, V2] = svdappend(U, S, V, b)
%SVDAPPEND Append a column to a singular value decomposition.
%   [U2,S2,V2] = SVDAPPEND(U,S,V,b) takes the singular value decomposition
%   A = U*S*V' of an m-by-n matrix A and returns the singular value
%   decomposition of [A b], where b is an m-element column vector.  S2 is the
%   column vector of singular values, sorted in decreasing order.
%
%   Method: split b into its component in the range of U and the orthogonal
%   remainder, b = U*p + rho*u_perp with p = U'*b and rho = ||b - U*p||.  Then
%       [A b] = [U u_perp] * [[S p],[0 rho]] * blkdiag(V,1)'
%   so only the small matrix [[S p],[0 rho]] has to be decomposed, the standard
%   "add a column to an SVD" update.  When U is square (the full SVD) b already
%   lies in the range of U, so rho vanishes and the compressed problem keeps m
%   rows.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed.,
%   Johns Hopkins University Press, 2013, sec. 12.5 (updating a singular value
%   decomposition); J. W. Demmel, "Applied Numerical Linear Algebra", SIAM,
%   1997, sec. 5.4.
%
%   Consistency with MATLAB: the singular values are returned as a column
%   vector, which is what MATLAB R2026a returns for this function; the singular
%   vectors themselves are only defined up to column phases, so callers should
%   compare the reconstruction U2*diag(S2)*V2' rather than the factors.

    arguments
        U
        S
        V
        b
    end
    [m, nu] = size(U);
    [ms, ns] = size(S);
    [mv, nv] = size(V);
    if mv ~= nv
        error('MATLAB:svdappend:VNotSquare', 'The third argument must be square.');
    end
    n = nv;
    if size(b, 1) ~= m || size(b, 2) ~= 1
        error('MATLAB:svdappend:UpdateSizeErrorAddCols', ...
              'When "columns" is specified, the fourth argument must have the same number of rows as the first argument.');
    end
    % Triangular factor of the thin problem, from the matrix or vector form S.
    Smat = zeros(n, n);
    nk = numel(S);
    if ms == 1 || ns == 1
        for i = 1:nk
            if i <= n
                Smat(i, i) = S(i);
            end
        end
    else
        for i = 1:n
            for j = 1:n
                Smat(i, j) = S(i, j);
            end
        end
    end
    p = U' * b;
    rvec = b - U * p;
    rho = norm(rvec);
    k = n + 1;
    if m < k
        k = m;
    end
    Vext = zeros(n + 1, n + 1);
    for i = 1:n
        for j = 1:n
            Vext(i, j) = V(i, j);
        end
    end
    Vext(n + 1, n + 1) = 1;
    uperp = zeros(m, 1);
    rtol = 1e-10 * (norm(b) + 1e-300);
    if rho > rtol
        for i = 1:m
            uperp(i) = rvec(i) / rho;
        end
    else
        Nu = null(U');
        if size(Nu, 2) > 0
            for i = 1:m
                uperp(i) = Nu(i, 1);
            end
        end
    end
    if nu == m
        % Square U: the compressed problem keeps m rows, p supplies the tail.
        M = zeros(m, n + 1);
        for i = 1:n
            for j = 1:n
                M(i, j) = Smat(i, j);
            end
            M(i, n + 1) = p(i);
        end
        if m > n
            for i = n + 1:m
                M(i, n + 1) = p(i);
            end
        end
        [Um, Sm, Vm] = svd(M);
        U2 = U * Um(:, 1:k);
    else
        % Thin U: the compressed problem is [[S p],[0 rho]], of size n+1.
        M = zeros(n + 1, n + 1);
        for i = 1:n
            for j = 1:n
                M(i, j) = Smat(i, j);
            end
            M(i, n + 1) = p(i);
        end
        M(n + 1, n + 1) = rho;
        [Um, Sm, Vm] = svd(M);
        U2 = [U, uperp] * Um(:, 1:k);
    end
    V2 = Vext * Vm(:, 1:k);
    S2 = zeros(k, 1);
    for i = 1:k
        S2(i) = Sm(i, i);
    end
    if isreal(U) && isreal(S) && isreal(V) && isreal(b)
        U2 = real(U2);
        V2 = real(V2);
        S2 = real(S2);
    end
end
