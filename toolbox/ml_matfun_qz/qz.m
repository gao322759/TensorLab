function [AA, BB, Q, Z] = qz(A, B, flag)
%QZ Generalized Schur (QZ) decomposition.
%   [AA,BB,Q,Z] = QZ(A,B) returns the unitary matrices Q and Z and the upper
%   triangular matrices AA and BB with
%       Q*A*Z = AA,   Q*B*Z = BB,   Q'*Q = I,   Z'*Z = I,
%   so that the generalized eigenvalues of (A,B) are AA(i,i)/BB(i,i).
%   [AA,BB,Q,Z] = QZ(A,B,'complex') requests the complex form, which is what
%   this implementation always returns.
%   AA = QZ(A,B) is the first output of this build, see the note below.
%
%   Method (three Givens sweeps):
%   1. B is reduced to upper triangular form by plane rotations from the left
%      (a QR factorization of B by rotations), and the same rotations are
%      applied to A and accumulated in Q.
%   2. For k = 1:n-2 the coupling A(k+2:n,k) is annihilated with further row
%      rotations, which fills the trailing block of BB; that block is then
%      re-triangularized from the right by a column sweep.  The two alternating
%      sweeps leave A upper Hessenberg and B upper triangular, the
%      Hessenberg-triangular form of the pencil.
%   3. Single-shift QZ iterations on the Hessenberg-triangular pair: with
%      mu = AA(m,m)/BB(m,m), a rotation on rows 1,2 annihilates the first
%      component of [AA(1,1)-mu*BB(1,1); AA(2,1)] and the resulting bulges are
%      chased down with alternating column and row rotations.  A negligible
%      subdiagonal AA(m,m-1) deflates the problem.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed.,
%   Johns Hopkins University Press, 2013, sec. 7.7 (Algorithm 7.7.1,
%   Hessenberg-triangular reduction; Algorithm 7.7.3, the QZ step);
%   C. B. Moler and G. W. Stewart, "An algorithm for generalized matrix
%   eigenvalue problems", SIAM J. Numer. Anal. 10 (1973) 241-256.
%
%   Differences from MATLAB:
%   1. A single-output call returns AA and the form is always complex; for a
%      real pencil whose spectrum contains complex conjugate pairs MATLAB
%      returns real quasitriangular factors (2-by-2 blocks), this build
%      returns complex triangular ones.  The identities above hold either way.
%   2. The eigenvalue order on the diagonal follows the shifts of the
%      iteration and need not coincide with the order MATLAB chooses.
%   3. A singular B (zero diagonal entry of BB to working accuracy) raises
%      QZ:SINGULARPENCIL instead of deflating an infinite eigenvalue.

    arguments
        A
        B
        flag = 'real'
    end
    [m, n] = size(A);
    [mb, nb] = size(B);
    if m ~= n
        error('MATLAB:square', 'Matrix must be square.');
    end
    if mb ~= nb || mb ~= n
        error('MATLAB:dimagree', 'Matrix dimensions must agree.');
    end
    if isnumeric(flag)
        error('MATLAB:qz:unknownOption', 'Unknown option.');
    end
    if ~(strcmp(flag, 'real') || strcmp(flag, 'complex'))
        error('MATLAB:qz:unknownOption', 'Unknown option.');
    end
    AA = A + 0i;
    BB = B + 0i;
    Q = eye(n);
    Z = eye(n);
    if n == 0
        return
    end
    if n == 1
        return
    end
    epsm = 2.2204460492503131e-16;
    % ---- 1. B -> upper triangular by rotations from the left.
    for k = 1:n - 1
        for i = n:-1:k + 1
            a = BB(i - 1, k);
            b = BB(i, k);
            rr = sqrt(abs(a) ^ 2 + abs(b) ^ 2);
            if abs(b) > 0 && rr > 0
                cc = a / rr;
                ss = b / rr;
                for col = 1:n
                    x1 = BB(i - 1, col);
                    x2 = BB(i, col);
                    BB(i - 1, col) = conj(cc) * x1 + conj(ss) * x2;
                    BB(i, col) = -ss * x1 + cc * x2;
                end
                for col = 1:n
                    x1 = AA(i - 1, col);
                    x2 = AA(i, col);
                    AA(i - 1, col) = conj(cc) * x1 + conj(ss) * x2;
                    AA(i, col) = -ss * x1 + cc * x2;
                end
                for row = 1:n
                    q1 = Q(row, i - 1);
                    q2 = Q(row, i);
                    Q(row, i - 1) = cc * q1 + ss * q2;
                    Q(row, i) = -conj(ss) * q1 + conj(cc) * q2;
                end
            end
        end
    end
    % ---- 2. A -> upper Hessenberg while B stays triangular.
    for k = 1:n - 2
        p = n - k;
        for i = n:-1:k + 2
            a = AA(i - 1, k);
            b = AA(i, k);
            rr = sqrt(abs(a) ^ 2 + abs(b) ^ 2);
            if abs(b) > 0 && rr > 0
                cc = a / rr;
                ss = b / rr;
                for col = 1:n
                    x1 = AA(i - 1, col);
                    x2 = AA(i, col);
                    AA(i - 1, col) = conj(cc) * x1 + conj(ss) * x2;
                    AA(i, col) = -ss * x1 + cc * x2;
                end
                for col = 1:n
                    x1 = BB(i - 1, col);
                    x2 = BB(i, col);
                    BB(i - 1, col) = conj(cc) * x1 + conj(ss) * x2;
                    BB(i, col) = -ss * x1 + cc * x2;
                end
                for row = 1:n
                    q1 = Q(row, i - 1);
                    q2 = Q(row, i);
                    Q(row, i - 1) = cc * q1 + ss * q2;
                    Q(row, i) = -conj(ss) * q1 + conj(cc) * q2;
                end
            end
        end
        % Re-triangularize the trailing block BB(k+1:n,k+1:n) from the right:
        % the transposed sweep zeroes the entries above the diagonal of the
        % transpose, that is the entries below the diagonal of the block.
        for jj = p:-1:2
            for ii = 1:jj - 1
                a = BB(k + jj, k + ii);
                b = BB(k + jj, k + ii + 1);
                rr = sqrt(abs(a) ^ 2 + abs(b) ^ 2);
                if abs(a) > 0 && rr > 0
                    cc = b / rr;
                    ss = -a / rr;
                    for row = 1:n
                        x1 = BB(row, k + ii);
                        x2 = BB(row, k + ii + 1);
                        BB(row, k + ii) = cc * x1 + ss * x2;
                        BB(row, k + ii + 1) = -conj(ss) * x1 + conj(cc) * x2;
                    end
                    for row = 1:n
                        x1 = AA(row, k + ii);
                        x2 = AA(row, k + ii + 1);
                        AA(row, k + ii) = cc * x1 + ss * x2;
                        AA(row, k + ii + 1) = -conj(ss) * x1 + conj(cc) * x2;
                    end
                    for row = 1:n
                        z1 = Z(row, k + ii);
                        z2 = Z(row, k + ii + 1);
                        Z(row, k + ii) = cc * z1 + ss * z2;
                        Z(row, k + ii + 1) = -conj(ss) * z1 + conj(cc) * z2;
                    end
                end
            end
        end
    end
    % The trailing block sweep above can leave rounding below the diagonal.
    for i = 2:n
        for j = 1:i - 1
            BB(i, j) = 0;
        end
    end
    % ---- 3. single-shift QZ iterations.
    hi = n;
    lo = 1;
    iter = 0;
    maxiter = 100 + 60 * n;
    while hi > 1
        % Deflate decoupled 1-by-1 blocks at the top of the active pencil.
        moved = 1;
        while moved == 1 && lo < hi
            if abs(AA(lo + 1, lo)) <= 4 * epsm * (abs(AA(lo, lo)) + abs(AA(lo + 1, lo + 1)) + 1e-300)
                AA(lo + 1, lo) = 0;
                lo = lo + 1;
            else
                moved = 0;
            end
        end
        if lo >= hi
            hi = hi - 1;
            lo = 1;
        elseif abs(AA(hi, hi - 1)) <= 4 * epsm * (abs(AA(hi - 1, hi - 1)) + abs(AA(hi, hi)) + 1e-300)
            AA(hi, hi - 1) = 0;
            hi = hi - 1;
            lo = 1;
        elseif abs(BB(hi, hi)) <= 4 * epsm * (abs(BB(hi - 1, hi - 1)) + 1e-300)
            error('qz:singularPencil', ...
                  'The pencil (A,B) is singular: B is not invertible to working accuracy.');
        else
            iter = iter + 1;
            if iter > maxiter
                error('qz:qzNoConvergence', ...
                      'The generalized Schur decomposition failed to converge.');
            end
            % Shift: the eigenvalue of the trailing 2-by-2 pencil closest to
            % the Rayleigh quotient AA(hi,hi)/BB(hi,hi).  The 2-by-2 pencil
            % has the characteristic polynomial
            %   (e*g)*mu^2 + (f*c - a*g - d*e)*mu + (a*d - b*c) = 0
            % because BB is upper triangular.
            a1 = AA(hi - 1, hi - 1);
            b1 = AA(hi - 1, hi);
            c1 = AA(hi, hi - 1);
            d1 = AA(hi, hi);
            e1 = BB(hi - 1, hi - 1);
            f1 = BB(hi - 1, hi);
            g1 = BB(hi, hi);
            mu = d1 / g1;
            qa = e1 * g1;
            qb = f1 * c1 - a1 * g1 - d1 * e1;
            qc = a1 * d1 - b1 * c1;
            if abs(qa) > 1e-300
                disc = sqrt(qb ^ 2 - 4 * qa * qc);
                m1 = (-qb + disc) / (2 * qa);
                m2 = (-qb - disc) / (2 * qa);
                if abs(m2 - mu) < abs(m1 - mu)
                    mu = m2;
                else
                    mu = m1;
                end
            end
            % first rotation: rows (lo,lo+1), zeroing AA(lo+1,lo).
            a = AA(lo, lo) - mu * BB(lo, lo);
            b = AA(lo + 1, lo);
            rr = sqrt(abs(a) ^ 2 + abs(b) ^ 2);
            if rr > 0
                cc = a / rr;
                ss = b / rr;
                for col = 1:n
                    x1 = AA(lo, col);
                    x2 = AA(lo + 1, col);
                    AA(lo, col) = conj(cc) * x1 + conj(ss) * x2;
                    AA(lo + 1, col) = -ss * x1 + cc * x2;
                end
                for col = 1:n
                    x1 = BB(lo, col);
                    x2 = BB(lo + 1, col);
                    BB(lo, col) = conj(cc) * x1 + conj(ss) * x2;
                    BB(lo + 1, col) = -ss * x1 + cc * x2;
                end
                for row = 1:n
                    q1 = Q(row, lo);
                    q2 = Q(row, lo + 1);
                    Q(row, lo) = cc * q1 + ss * q2;
                    Q(row, lo + 1) = -conj(ss) * q1 + conj(cc) * q2;
                end
            end
            % chase the bulges down the active block.
            for k = lo:hi - 1
                a = BB(k + 1, k);
                b = BB(k + 1, k + 1);
                rr = sqrt(abs(a) ^ 2 + abs(b) ^ 2);
                if abs(a) > 0 && rr > 0
                    cc = b / rr;
                    ss = -a / rr;
                    for row = 1:n
                        x1 = BB(row, k);
                        x2 = BB(row, k + 1);
                        BB(row, k) = cc * x1 + ss * x2;
                        BB(row, k + 1) = -conj(ss) * x1 + conj(cc) * x2;
                    end
                    for row = 1:n
                        x1 = AA(row, k);
                        x2 = AA(row, k + 1);
                        AA(row, k) = cc * x1 + ss * x2;
                        AA(row, k + 1) = -conj(ss) * x1 + conj(cc) * x2;
                    end
                    for row = 1:n
                        z1 = Z(row, k);
                        z2 = Z(row, k + 1);
                        Z(row, k) = cc * z1 + ss * z2;
                        Z(row, k + 1) = -conj(ss) * z1 + conj(cc) * z2;
                    end
                end
                if k + 2 <= hi
                    a = AA(k + 1, k);
                    b = AA(k + 2, k);
                    rr = sqrt(abs(a) ^ 2 + abs(b) ^ 2);
                    if abs(b) > 0 && rr > 0
                        cc = a / rr;
                        ss = b / rr;
                        for col = 1:n
                            x1 = AA(k + 1, col);
                            x2 = AA(k + 2, col);
                            AA(k + 1, col) = conj(cc) * x1 + conj(ss) * x2;
                            AA(k + 2, col) = -ss * x1 + cc * x2;
                        end
                        for col = 1:n
                            x1 = BB(k + 1, col);
                            x2 = BB(k + 2, col);
                            BB(k + 1, col) = conj(cc) * x1 + conj(ss) * x2;
                            BB(k + 2, col) = -ss * x1 + cc * x2;
                        end
                        for row = 1:n
                            q1 = Q(row, k + 1);
                            q2 = Q(row, k + 2);
                            Q(row, k + 1) = cc * q1 + ss * q2;
                            Q(row, k + 2) = -conj(ss) * q1 + conj(cc) * q2;
                        end
                    end
                end
            end
            % keep the triangular profile exact.
            for i = lo + 1:hi
                for j = 1:i - 1
                    BB(i, j) = 0;
                end
                for j = 1:i - 2
                    AA(i, j) = 0;
                end
            end
        end
    end
    for i = 2:n
        for j = 1:i - 1
            AA(i, j) = 0;
            BB(i, j) = 0;
        end
    end
    % Q accumulated the transpose of the product of the row rotations; MATLAB
    % documents Q*A*Z = AA, which is the conjugate transpose of that product.
    Q = Q';
end
