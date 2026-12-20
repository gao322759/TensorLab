function e = ordeig(T1, T2)
%ORDEIG Eigenvalues of a quasitriangular or of a generalized Schur matrix.
%   E = ORDEIG(T) returns the eigenvalues of the quasitriangular matrix T in
%   the order in which they appear on the diagonal: a 2-by-2 diagonal block
%   contributes its complex conjugate pair (the eigenvalue with positive
%   imaginary part first).
%   E = ORDEIG(AA,BB) returns the generalized eigenvalues of the matrix pair
%   (AA,BB) in the order in which they appear on the diagonals, that is
%   E = diag(AA)./diag(BB).
%
%   Reference: B. Kagstrom and P. Poromaa, "LAPACK-style algorithms and
%   software for solving the generalized eigenvalue problem", ACM Trans.
%   Math. Software 22 (1996), 160-186 (ordering of a generalized Schur form);
%   G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed., sec. 7.6
%   (real Schur form and its 2-by-2 blocks).

    arguments
        T1
        T2 = []
    end
    if isempty(T2)
        T = T1;
        [n1, n2] = size(T);
        if n1 ~= n2
            error('MATLAB:ordeig:inputMustBeSquareStandard', ...
                  'Input matrix must be square.');
        end
        n = n1;
        e = zeros(n, 1);
        i = 1;
        while i <= n
            if i < n && abs(T(i + 1, i)) > 0
                a = T(i, i);
                b = T(i, i + 1);
                c = T(i + 1, i);
                d = T(i + 1, i + 1);
                tr = (a + d) / 2;
                disc = sqrt(((a - d) / 2)^2 + b * c);
                r1 = tr + disc;
                r2 = tr - disc;
                if imag(r1) < 0
                    e(i) = r2;
                    e(i + 1) = r1;
                else
                    e(i) = r1;
                    e(i + 1) = r2;
                end
                i = i + 2;
            else
                e(i) = T(i, i);
                i = i + 1;
            end
        end
    else
        AA = T1;
        BB = T2;
        [n1, n2] = size(AA);
        [m1, m2] = size(BB);
        if n1 ~= n2 || n1 ~= m1 || n2 ~= m2
            error('MATLAB:ordeig:inputMustBeSquareStandard', ...
                  'Input matrices must be square and of the same size.');
        end
        da = diag(AA);
        db = diag(BB);
        e = da ./ db;
    end
end
