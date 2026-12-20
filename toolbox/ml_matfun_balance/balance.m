function [B, T] = balance(A, opt)
%BALANCE Diagonal similarity scaling (and optional permutation) of a matrix.
%   B = BALANCE(A) returns the balanced matrix: eigenvalues are isolated by
%   a permutation and the remaining block is scaled by powers of two so that
%   the row and column sums are of comparable size.
%   [B,T] = BALANCE(A) also returns the accumulated transformation with
%   B = T\A*T.  BALANCE(A,'noperm') skips the permutation phase.
%
%   Kernel note: MATLAB documents the two-output order [T,B]; this build
%   cannot read NARGOUT (RunMat K1), so the single-output form keeps
%   MATLAB's B = BALANCE(A) contract and T is the second output.
%
%   Reference: EISPACK BALANC / LAPACK DGEBAL, documented in Golub & Van
%   Loan, Matrix Computations, 4th ed., §7.5.1 ("balancing" by a diagonal
%   similarity with radix 2, preceded by a permutation that isolates
%   eigenvalues).  The scaling itself is not unique; see RUN_REPORT.md for
%   the measured difference against MATLAB R2026a on the documented example.
    arguments
        A
        opt = ''
    end
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:square', 'Matrix must be square.');
    end
    B = A;
    T = eye(n);
    if n < 2
        return
    end
    noperm = strcmp(opt, 'noperm');
    scl = ones(n, 1);
    % ---- permutation phase: move isolated eigenvalues to the bottom-right
    k = 1;
    l = n;
    if ~noperm
        con = true;
        while con
            found = false;
            j = l;
            while (j >= k) && ~found
                c = 0;
                r = 0;
                for i = k:l
                    if i ~= j
                        c = c + abs(B(i, j));
                        r = r + abs(B(j, i));
                    end
                end
                if (c == 0) && (r == 0)
                    if j ~= l
                        % swap rows/columns j and l of B, columns of T
                        rb = B(j, :);
                        rb2 = B(l, :);
                        B(j, :) = rb2;
                        B(l, :) = rb;
                        cb = B(:, j);
                        cb2 = B(:, l);
                        B(:, j) = cb2;
                        B(:, l) = cb;
                    end
                    l = l - 1;
                    found = true;
                end
                j = j - 1;
            end
            if ~found
                con = false;
            end
        end
    end
    % ---- scaling phase: powers of two on the active block
    for i = k:l
        c = 0;
        r = 0;
        for j = k:l
            if j ~= i
                c = c + abs(B(j, i));
                r = r + abs(B(i, j));
            end
        end
        f = 1;
        s = c + r;
        guard = 0;
        while (c < r / 2) && (c > 0) && (guard < 500)
            c = c * 4;
            f = f * 2;
            guard = guard + 1;
        end
        while (c >= r * 2) && (c > 0) && (guard < 500)
            c = c / 4;
            f = f / 2;
            guard = guard + 1;
        end
        if (c > 0) && ((c + r) / f < 0.95 * s)
            B(i, :) = B(i, :) / f;
            B(:, i) = B(:, i) * f;
            scl(i) = scl(i) * f;
        end
    end
    T = diag(scl);
end
