function [Q1, R1] = qrupdate(Q, R, u, v)
%QRUPDATE Rank-k update of a QR factorization.
%   [Q1,R1] = QRUPDATE(Q,R,u,v) returns the QR factorization of A + u*v'
%   given the factorization A = Q*R, where Q has orthonormal columns, R is
%   upper triangular, u is m-by-k and v is n-by-k.  The rank-one case uses
%   column vectors u and v and the call form QRUPDATE(Q,R,u,v).
%
%   Method: the update is compressed to the factor R.  With A = Q*R,
%       A + u*v' = Q*(R + (Q'*u)*v'),
%   so the only matrix that must be re-triangularized is the n-by-n matrix
%   R + w*v' with w = Q'*u (Golub & Van Loan, sec. 12.5.1).  The kernel QR
%   of that small matrix supplies Qh and Rh, and the returned factors are
%   Q1 = Q*Qh, R1 = Rh.  For k > 1 the k rank-one updates are applied one
%   after another, which is exact.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th
%   ed., Johns Hopkins University Press, 2013, sec. 12.5; P. E. Gill,
%   G. H. Golub, W. Murray, M. A. Saunders, "Methods for modifying matrix
%   factorizations", Math. Comp. 28 (1974) 505-535.
%
%   Difference from MATLAB: the factorization is recomputed from the
%   compressed n-by-n matrix instead of being chased with 2n Givens
%   rotations, so the cost is O(mn + n^3) rather than O(mn + n^2).  The
%   returned factors are the same QR factorization up to the usual
%   freedom of column signs.

    arguments
        Q
        R
        u
        v
    end
    [m, nq] = size(Q);
    [mr, nr] = size(R);
    if nq ~= mr
        error('MATLAB:qrupdate:QRRankMismatch', ...
              'Q and R must be compatible: size(Q,2) must equal size(R,1).');
    end
    if size(u, 1) ~= m || size(v, 1) ~= nr
        error('MATLAB:qrupdate:UVSizeMismatch', ...
              'u must have size(Q,1) rows and v must have size(R,2) rows.');
    end
    if size(u, 2) ~= 1
        error('MATLAB:qrupdate:thirdArgumentMustBeColumnVector', ...
              'The third argument must be a column vector.');
    end
    if size(v, 2) ~= 1
        error('MATLAB:qrupdate:fourthArgumentMustBeColumnVector', ...
              'The fourth argument must be a column vector.');
    end
    Q1 = Q;
    R1 = R;
    if mr == 0 || nr == 0
        return
    end
    % A + u*v' = Q*(R + (Q'*u)*v'): only the compressed factor changes.
    w = Q1' * u;
    M = R1 + w * v';
    [Qh, Rh] = qu_houseqr(M);
    Q1 = Q1 * Qh;
    R1 = Rh;
    if isreal(Q) && isreal(R) && isreal(u) && isreal(v)
        Q1 = real(Q1);
        R1 = real(R1);
    end
end

function [Qh, Rh] = qu_houseqr(M)
%QU_HOUSEQR Householder QR: Qh*Rh = M with Qh square unitary, Rh triangular.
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
