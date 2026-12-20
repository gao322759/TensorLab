function [U2, T2] = rsf2csf(U, T)
%RSF2CSF Convert a real Schur form to a complex Schur form.
%   [U2,T2] = RSF2CSF(U,T) takes the real quasitriangular Schur form T with
%   its orthogonal matrix U, so that A = U*T*U', and returns the complex
%   triangular Schur form T2 with the unitary matrix U2, so that
%   A = U2*T2*U2'.
%
%   Method: every 2-by-2 diagonal block of a real quasitriangular matrix has
%   a complex conjugate pair a+-b*i on its diagonal.  For such a block B the
%   eigenvector v of the eigenvalue with positive imaginary part is computed
%   from (B - lambda*I)*v = 0 and completed to the unitary matrix
%   W = [v/||v||, [conj(v2); -conj(v1)]]; then W'*B*W is upper triangular
%   with lambda in the (1,1) position, because the second column of W is
%   orthogonal to the eigenvector.  Applying W to rows and columns i,i+1 and
%   accumulating U <- U*W leaves the rest of the quasitriangular form intact
%   and makes the block triangular.  1-by-1 blocks need no transformation.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th
%   ed., Johns Hopkins University Press, 2013, sec. 7.6.3 (real Schur form
%   and its complex counterpart); J. H. Wilkinson, "The Algebraic Eigenvalue
%   Problem", Oxford, 1965, ch. 2.
%
%   Note: as in MATLAB the eigenvector, and therefore the phase of the
%   transformed block, is not unique.

    arguments
        U
        T
    end
    [m, n] = size(T);
    if m ~= n
        error('MATLAB:rsf2csf:inputMustBeSquare', 'Input matrix must be square.');
    end
    [mu, nu] = size(U);
    if mu ~= n || nu ~= n
        error('MATLAB:rsf2csf:inputSizeMismatch', ...
              'U and T must be square matrices of the same size.');
    end
    if ~isreal(T)
        error('MATLAB:rsf2csf:inputMustBeReal', ...
              'T must be in real Schur form.');
    end
    for i = 2:n
        for j = 1:i - 2
            if T(i, j) ~= 0
                error('MATLAB:rsf2csf:inputNotQuasitriangular', ...
                      'T must be in real Schur form.');
            end
        end
    end
    % A block-free T is already upper triangular: nothing to transform.
    nblk = 0;
    for i = 1:n - 1
        if T(i + 1, i) ~= 0
            nblk = nblk + 1;
        end
    end
    U2 = U;
    T2 = T;
    if nblk == 0
        return
    end
    U2 = U + 0i;
    T2 = T + 0i;
    i = 1;
    while i < n
        if abs(T2(i + 1, i)) > 0
            a = T2(i, i);
            b = T2(i, i + 1);
            c = T2(i + 1, i);
            d = T2(i + 1, i + 1);
            disc = sqrt(((a - d) / 2) ^ 2 + b * c);
            lam = (a + d) / 2 + disc;
            lmi = imag(lam);
            if lmi < 0
                lam = (a + d) / 2 - disc;
            end
            v = [b; lam - a];
            if abs(b) == 0
                v = [lam - d; c];
            end
            nv = norm(v);
            if nv == 0
                error('rsf2csf:degenerateBlock', ...
                      'A 2-by-2 diagonal block is degenerate.');
            end
            v = v / nv;
            w11 = v(1);
            w21 = v(2);
            w12 = conj(v(2));
            w22 = -conj(v(1));
            % rows i,i+1 <- W' * rows
            for col = 1:n
                x1 = T2(i, col);
                x2 = T2(i + 1, col);
                T2(i, col) = conj(w11) * x1 + conj(w21) * x2;
                T2(i + 1, col) = conj(w12) * x1 + conj(w22) * x2;
            end
            % columns i,i+1 <- columns * W
            for row = 1:n
                y1 = T2(row, i);
                y2 = T2(row, i + 1);
                T2(row, i) = y1 * w11 + y2 * w21;
                T2(row, i + 1) = y1 * w12 + y2 * w22;
            end
            % U <- U * W on columns i,i+1
            for row = 1:n
                z1 = U2(row, i);
                z2 = U2(row, i + 1);
                U2(row, i) = z1 * w11 + z2 * w21;
                U2(row, i + 1) = z1 * w12 + z2 * w22;
            end
            T2(i + 1, i) = 0;
            i = i + 2;
        else
            i = i + 1;
        end
    end
end
