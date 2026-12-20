function [L, D, P] = ldl(A)
%LDL Block LDL' factorization of a Hermitian (symmetric) matrix.
%   [L,D,P] = LDL(A) returns a unit lower triangular L, a block diagonal D
%   with 1-by-1 and 2-by-2 blocks and a permutation matrix P such that
%   P*A*P' = L*D*L'.  For a positive definite A every block of D is 1-by-1
%   and no interchanges occur, so D is diagonal and P is the identity --
%   the classical LDL' factorization.
%
%   Pivoting: Bunch-Kaufman symmetric pivoting with the threshold
%   alpha = (1+sqrt(17))/8.
%
%   Reference: Bunch & Kaufman, "Some stable methods for calculating
%   inertia and solving symmetric linear systems", Math. Comp. 31(137),
%   1977; Golub & Van Loan, Matrix Computations, 4th ed., Algorithm 4.4.1.
%   The factorization is not unique; the measured agreement with MATLAB is
%   recorded in RUN_REPORT.md.
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:ldl:inputMustBeSquare', 'Input matrix must be square.');
    end
    L = eye(n);
    D = zeros(n, n);
    P = eye(n);
    if n == 0
        return
    end
    if ~isreal(A)
        error('MATLAB:ldl:inputMustBeReal', ...
              'This build supports real symmetric inputs only.');
    end
    dev = norm(A - A', 'fro');
    sc = norm(A, 'fro');
    if dev > 1e-12 * sc
        error('MATLAB:ldl:inputMustBeHermitian', ...
              'Input matrix must be symmetric.');
    end
    W = A;
    alpha = (1 + sqrt(17)) / 8;
    k = 1;
    while k <= n
        if k == n
            d = W(k, k);
            if d == 0
                error('MATLAB:ldl:zeroPivot', 'Matrix is singular to working precision.');
            end
            D(k, k) = d;
            k = k + 1;
        else
            mu = 0;
            r = k + 1;
            for i = k + 1:n
                a = abs(W(i, k));
                if a > mu
                    mu = a;
                    r = i;
                end
            end
            akk = abs(W(k, k));
            if akk >= alpha * mu && akk > 0
                % 1x1 pivot without interchange
                d = W(k, k);
                D(k, k) = d;
                col = W(k + 1:n, k);
                lc = col / d;
                L(k + 1:n, k) = lc;
                W(k + 1:n, k + 1:n) = W(k + 1:n, k + 1:n) - lc * col';
                k = k + 1;
            else
                arr = abs(W(r, r));
                if arr >= alpha * mu && arr > 0
                    % 1x1 pivot after interchanging k and r
                    if r ~= k
                        rw = W(k, :);
                        rw2 = W(r, :);
                        W(k, :) = rw2;
                        W(r, :) = rw;
                        cw = W(:, k);
                        cw2 = W(:, r);
                        W(:, k) = cw2;
                        W(:, r) = cw;
                        pw = P(:, k);
                        pw2 = P(:, r);
                        P(:, k) = pw2;
                        P(:, r) = pw;
                    end
                    d = W(k, k);
                    D(k, k) = d;
                    col = W(k + 1:n, k);
                    lc = col / d;
                    L(k + 1:n, k) = lc;
                    W(k + 1:n, k + 1:n) = W(k + 1:n, k + 1:n) - lc * col';
                    k = k + 1;
                else
                    % 2x2 pivot on rows/columns k and r
                    if r ~= k + 1
                        rw = W(k + 1, :);
                        rw2 = W(r, :);
                        W(k + 1, :) = rw2;
                        W(r, :) = rw;
                        cw = W(:, k + 1);
                        cw2 = W(:, r);
                        W(:, k + 1) = cw2;
                        W(:, r) = cw;
                        pw = P(:, k + 1);
                        pw2 = P(:, r);
                        P(:, k + 1) = pw2;
                        P(:, r) = pw;
                    end
                    D(k, k) = W(k, k);
                    D(k, k + 1) = W(k, k + 1);
                    D(k + 1, k) = W(k + 1, k);
                    D(k + 1, k + 1) = W(k + 1, k + 1);
                    Dk = zeros(2, 2);
                    Dk(1, 1) = W(k, k);
                    Dk(1, 2) = W(k, k + 1);
                    Dk(2, 1) = W(k + 1, k);
                    Dk(2, 2) = W(k + 1, k + 1);
                    if k + 2 <= n
                        cols = W(k + 2:n, k:k + 1);
                        Lc = cols / Dk;
                        L(k + 2:n, k:k + 1) = Lc;
                        W(k + 2:n, k + 2:n) = W(k + 2:n, k + 2:n) - Lc * Dk * Lc';
                    end
                    k = k + 2;
                end
            end
        end
    end
end
