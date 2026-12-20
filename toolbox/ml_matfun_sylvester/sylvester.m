function X = sylvester(A, B, C)
%SYLVESTER Solve the Sylvester equation A*X + X*B = C.
%   X = SYLVESTER(A,B,C) returns the m-by-n matrix X that solves
%       A*X + X*B = C,
%   where A is m-by-m, B is n-by-n and C is m-by-n.  The solution is unique
%   when A and -B have no eigenvalue in common.
%
%   Method (Bartels-Stewart): with unitary Schur decompositions
%       A = U1*S1*U1',   B = U2*S2*U2'
%   (S1, S2 upper triangular) the equation becomes
%       S1*Y + Y*S2 = F,   F = U1'*C*U2,
%   which is solved for Y by back substitution on the columns of Y: because
%   S2 is upper triangular, column j of Y involves only the columns 1..j-1,
%   and within a column the triangular system (S1 + S2(j,j)*I)*y = ... is
%   solved from the last row upwards.  Finally X = U1*Y*U2'.  The two
%   Schur forms are the standard way to decouple the equation; MATLAB's own
%   SYLVESTER follows the same reduction.
%
%   Reference: R. H. Bartels and G. W. Stewart, "Algorithm 432: Solution of
%   the matrix equation AX + XB = C", Communications of the ACM 15 (1972)
%   820-826; G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed.,
%   Johns Hopkins University Press, 2013, sec. 7.6.3; B. Kagstrom and
%   P. Poromaa, "Distributed and shared memory block algorithms for the
%   triangular Sylvester equation", SIAM J. Matrix Anal. Appl. 17 (1996)
%   212-236 (triangular back substitution).
%
%   The Schur forms are computed by the toolbox SCHUR (Householder Hessenberg
%   reduction plus shifted QR).  For a real input with complex conjugate
%   eigenvalues that routine returns the complex triangular form instead of
%   MATLAB's real quasi-triangular 2-by-2 blocks; the solved equation and its
%   solution are identical either way.

    arguments
        A
        B
        C
    end
    [ma, na] = size(A);
    [mb, nb] = size(B);
    [mc, nc] = size(C);
    if ma ~= na || mb ~= nb
        error('MATLAB:sylvester:inputMustBeSquare', ...
              'The first and second inputs must be square matrices.');
    end
    if ma ~= mc || nb ~= nc
        error('MATLAB:sylvester:inputMustBeCompatibleSize', ...
              'The sizes of the inputs must be compatible.');
    end
    if issparse(A) || issparse(B) || issparse(C)
        error('MATLAB:sylvester:inputMustBeFull', 'Inputs must be full matrices.');
    end
    oktype = strcmp(class(A), 'double') || strcmp(class(A), 'single');
    if oktype
        oktype = strcmp(class(B), 'double') || strcmp(class(B), 'single');
    end
    if oktype
        oktype = strcmp(class(C), 'double') || strcmp(class(C), 'single');
    end
    if ~oktype
        error('MATLAB:sylvester:inputType', 'Inputs must be single or double.');
    end
    X = zeros(ma, nb);
    if ma == 0 || nb == 0
        return
    end
    % ---- scalar equation a*x + x*b = c.
    if ma == 1 && nb == 1
        X = C / (A + B);
        return
    end
    % ---- 1. Schur forms (complex triangular factors).
    [U1, S1] = schur(A, 'complex');
    [U2, S2] = schur(B, 'complex');
    % ---- 2. Right-hand side in the Schur basis.
    F = U1' * C * U2;
    % ---- 3. Solve S1*Y + Y*S2 = F by back substitution on the columns.
    % Every element is touched through scalar indexing: the triangular solve
    % is a scalar recurrence, and scalar arithmetic keeps the shape of the
    % intermediate values unambiguous (a 1-element block read is a scalar in
    % this runtime).
    Y = zeros(ma, nb) + 0i;
    jj = 1;
    while jj <= nb
        ii = ma;
        while ii >= 1
            acc = F(ii, jj);
            kk = 1;
            while kk < jj
                acc = acc - Y(ii, kk) * S2(kk, jj);
                kk = kk + 1;
            end
            kk = ii + 1;
            while kk <= ma
                acc = acc - S1(ii, kk) * Y(kk, jj);
                kk = kk + 1;
            end
            % A 1-by-1 Schur factor is a scalar in this runtime and cannot be
            % indexed, so read its single entry through the factor itself.
            d1 = S1;
            if ma > 1
                d1 = S1(ii, ii);
            end
            d2 = S2;
            if nb > 1
                d2 = S2(jj, jj);
            end
            Y(ii, jj) = acc / (d1 + d2);
            ii = ii - 1;
        end
        jj = jj + 1;
    end
    % ---- 4. Back to the original basis.
    X = U1 * Y * U2';
    if isreal(A) && isreal(B) && isreal(C)
        if norm(imag(X), 'fro') <= 1e-13 * (norm(X, 'fro') + 1e-300)
            X = real(X);
        end
    end
end
