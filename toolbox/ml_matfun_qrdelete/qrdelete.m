function [Q1, R1] = qrdelete(Q, R, j, mode)
%QRDELETE Remove a column or row from a QR factorization.
%   [Q1,R1] = QRDELETE(Q,R,j) returns the QR factorization of A with the
%   column j removed, where A = Q*R.
%   [Q1,R1] = QRDELETE(Q,R,j,'col') is the same as the call form above.
%   [Q1,R1] = QRDELETE(Q,R,j,'row') returns the QR factorization of A with
%   the row j removed.
%
%   Method: with A = Q*R every removed column acts on the triangular factor
%   only,
%       A(:,j removed) = Q * (R with column j removed),
%   so the small n-by-(n-1) factor is re-triangularized with the kernel QR
%   and the result is Q1 = Q*Qh, R1 = Rh (Golub & Van Loan, sec. 12.5).
%   Removing a row is not a low-rank perturbation of the triangular factor;
%   the row-deleted matrix A1 = (Q*R)(j removed,:) is formed explicitly and
%   re-factorized, which is what the operation means.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th
%   ed., Johns Hopkins University Press, 2013, sec. 12.5 (deleting a column
%   from a QR factorization); P. E. Gill, G. H. Golub, W. Murray, M. A.
%   Saunders, "Methods for modifying matrix factorizations", Math. Comp. 28
%   (1974) 505-535.
%
%   Difference from MATLAB: the column case re-triangularizes the compressed
%   n-by-(n-1) factor with an O(n^3) QR instead of an O(n^2) Givens sweep,
%   and the row case costs a fresh factorization; both return the same QR
%   factorization up to the usual freedom of column signs.

    arguments
        Q
        R
        j
        mode = 'col'
    end
    [m, nq] = size(Q);
    [mr, nr] = size(R);
    if nq ~= mr
        error('MATLAB:qrdelete:QRRankMismatch', ...
              'Q and R must be compatible: size(Q,2) must equal size(R,1).');
    end
    wantRow = 0;
    okOpt = 1;
    if numel(mode) > 0
        if strcmp(mode, 'row')
            wantRow = 1;
        elseif ~strcmp(mode, 'col')
            okOpt = 0;
        end
    end
    if okOpt == 0
        error('MATLAB:qrdelete:unknownOption', 'Unknown option.');
    end
    if ~isreal(j) || numel(j) ~= 1 || j ~= floor(j)
        error('MATLAB:qrdelete:invalidIndex', 'The index must be a positive integer.');
    end
    isFullQ = (m == nq);
    if wantRow
        A = Q * R;
        if j < 1 || j > m
            error('MATLAB:qrdelete:invalidIndex', ...
                  'The row index is out of range.');
        end
        X = [A(1:j - 1, :); A(j + 1:m, :)];
        [Qh, Rh] = qd_houseqr(X);
        if isFullQ
            Q1 = Qh;
            R1 = Rh;
        else
            kout = nr;
            if m - 1 < kout
                kout = m - 1;
            end
            Q1 = Qh(:, 1:kout);
            R1 = Rh(1:kout, :);
        end
    else
        n = nr;
        if j < 1 || j > n
            error('MATLAB:qrdelete:invalidIndex', ...
                  'The column index is out of range.');
        end
        M = zeros(mr, 0) + 0i;
        for k = 1:n
            if k ~= j
                M = [M, R(:, k)];
            end
        end
        if nr == 1
            Q1 = zeros(m, 0);
            R1 = zeros(mr, 0);
        else
            [Qh, Rh] = qd_houseqr(M);
            Q1 = Q * Qh;
            R1 = Rh;
            if ~isFullQ
                k2 = n - 1;
                if m < k2
                    k2 = m;
                end
                Q1 = Q1(:, 1:k2);
                R1 = R1(1:k2, :);
            end
        end
    end
    if isreal(Q) && isreal(R)
        Q1 = real(Q1);
        R1 = real(R1);
    end
end

function [Qh, Rh] = qd_houseqr(M)
%QD_HOUSEQR Householder QR: Qh*Rh = M with Qh square unitary, Rh triangular.
    [m, n] = size(M);
    Qh = eye(m);
    Rh = M;
    kmax = n;
    if m < n
        kmax = m;
    end
    for k = 1:kmax
        pblk = m - k + 1;
        if pblk > 1
            x = Rh(k:m, k);
            nx = norm(x);
            if nx > 0
                ph = 1;
                if abs(x(1)) > 0
                    ph = x(1) / abs(x(1));
                end
                v = x;
                v(1) = x(1) + ph * nx;
                nv = norm(v);
                if nv > 0
                    v = v / nv;
                    w = v' * Rh(k:m, k:n);
                    Rh(k:m, k:n) = Rh(k:m, k:n) - 2 * (v * w);
                    z = Qh(1:m, k:m) * v;
                    Qh(1:m, k:m) = Qh(1:m, k:m) - 2 * (z * v');
                    for i = k + 1:m
                        Rh(i, k) = 0;
                    end
                end
            end
        end
    end
end
