function [Q1, R1] = qrinsert(Q, R, j, x, mode)
%QRINSERT Insert a column or row into a QR factorization.
%   [Q1,R1] = QRINSERT(Q,R,j,x) returns the QR factorization of A with the
%   column x inserted before the column j of A, where A = Q*R.
%   [Q1,R1] = QRINSERT(Q,R,j,x,'col') is the same as the call form above.
%   [Q1,R1] = QRINSERT(Q,R,j,x,'row') returns the QR factorization of A with
%   the row x inserted before the row j of A.
%   j = size(A,2)+1 appends the column (and j = size(A,1)+1 the row).
%
%   Method: with A = Q*R the inserted column only changes the triangular
%   factor,
%       [A(:,1:j-1), x, A(:,j:end)] = Q * [R(:,1:j-1), Q'*x, R(:,j:end)],
%   so the small n-by-(n+1) factor is re-triangularized with the kernel QR
%   and the result is Q1 = Q*Qh, R1 = Rh (Golub & Van Loan, sec. 12.5).
%   Inserting a row is not a low-rank perturbation of the triangular factor;
%   the row-augmented matrix is formed explicitly and re-factorized.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th
%   ed., Johns Hopkins University Press, 2013, sec. 12.5 (inserting a column
%   into a QR factorization); P. E. Gill, G. H. Golub, W. Murray, M. A.
%   Saunders, "Methods for modifying matrix factorizations", Math. Comp. 28
%   (1974) 505-535.
%
%   Difference from MATLAB: the column case re-triangularizes the compressed
%   factor with an O(n^3) QR instead of an O(n^2) Givens sweep, and the row
%   case costs a fresh factorization; both return the same QR factorization
%   up to the usual freedom of column signs.

    arguments
        Q
        R
        j
        x
        mode = 'col'
    end
    [m, nq] = size(Q);
    [mr, nr] = size(R);
    if nq ~= mr
        error('MATLAB:qrinsert:QRRankMismatch', ...
              'Q and R must be compatible: size(Q,2) must equal size(R,1).');
    end
    if isnumeric(mode)
        error('MATLAB:qrinsert:unknownOption', 'Unknown option.');
    end
    wantRow = 0;
    if numel(mode) > 0
        if strcmp(mode, 'row')
            wantRow = 1;
        elseif ~strcmp(mode, 'col')
            error('MATLAB:qrinsert:unknownOption', 'Unknown option.');
        end
    end
    if ~isreal(j) || numel(j) ~= 1 || j ~= floor(j)
        error('MATLAB:qrinsert:invalidIndex', 'The index must be a positive integer.');
    end
    isFullQ = (m == nq);
    if wantRow
        if size(x, 1) ~= 1 || size(x, 2) ~= nr
            error('MATLAB:qrinsert:invalidRow', ...
                  'The inserted row must be a row vector of the same length as the rows of A.');
        end
        if j < 1 || j > m + 1
            error('MATLAB:qrinsert:invalidIndex', ...
                  'The row index is out of range.');
        end
        A = Q * R;
        X = zeros(0, nr);
        for i = 1:j - 1
            X = [X; A(i, :)];
        end
        X = [X; x];
        for i = j:m
            X = [X; A(i, :)];
        end
        [Qh, Rh] = qi_houseqr(X);
        if isFullQ
            Q1 = Qh;
            R1 = Rh;
        else
            k = nr;
            if m + 1 < k
                k = m + 1;
            end
            Q1 = Qh(:, 1:k);
            R1 = Rh(1:k, :);
        end
    else
        if size(x, 1) ~= m || size(x, 2) ~= 1
            error('MATLAB:qrinsert:invalidColumn', ...
                  'The inserted column must have the same number of rows as A.');
        end
        if j < 1 || j > nr + 1
            error('MATLAB:qrinsert:invalidIndex', ...
                  'The column index is out of range.');
        end
        n = nr;
        w = Q' * x;
        M = zeros(mr, 0);
        for k = 1:j - 1
            M = [M, R(:, k)];
        end
        M = [M, w];
        for k = j:n
            M = [M, R(:, k)];
        end
        [Qh, Rh] = qi_houseqr(M);
        Q1 = Q * Qh;
        R1 = Rh;
        if ~isFullQ
            k2 = nr + 1;
            if m < k2
                k2 = m;
            end
            Q1 = Q1(:, 1:k2);
            R1 = R1(1:k2, :);
        end
    end
    if isreal(Q) && isreal(R) && isreal(x)
        Q1 = real(Q1);
        R1 = real(R1);
    end
end

function [Qh, Rh] = qi_houseqr(M)
%QI_HOUSEQR Householder QR: Qh*Rh = M with Qh square unitary, Rh triangular.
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
