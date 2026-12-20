function [U, T] = schur(A, flag)
%SCHUR Schur decomposition by unitary similarity.
%   [U,T] = SCHUR(A) returns the unitary matrix U and the Schur form T with
%   A = U*T*U', U'*U = I and T upper triangular.
%   [U,T] = SCHUR(A,'complex') returns the complex Schur form.
%   [U,T] = SCHUR(A,'real') is accepted; see the note on the real form.
%   T = SCHUR(A) returns the first output of this build, which is U (a
%   toolbox function here cannot branch on NARGOUT, see the note below).
%
%   Method: Householder reduction to upper Hessenberg form (HESS) followed by
%   shifted QR iterations.  One iteration factors T - mu*I = Q*R with the
%   kernel QR, overwrites T by R*Q + mu*I and accumulates U <- U*Q, where the
%   shift mu is the Wilkinson shift, that is the eigenvalue of the trailing
%   2-by-2 block closest to T(n,n).  A subdiagonal entry is set to zero and
%   the problem is deflated when it is negligible relative to its diagonal
%   neighbours.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th
%   ed., Johns Hopkins University Press, 2013, Algorithm 7.4.2 (Householder
%   reduction to Hessenberg form) and Algorithm 7.5.1 (shifted QR step);
%   J. H. Wilkinson, "The Algebraic Eigenvalue Problem", Oxford, 1965, ch. 8.
%
%   Differences from MATLAB (toolbox runtime and representation):
%   1. A single-output call returns U instead of T, because a function of
%      this build cannot read NARGOUT.  Use [U,T] = SCHUR(A).
%   2. For a real input whose spectrum contains complex conjugate pairs,
%      MATLAB returns the real quasi-triangular form (2-by-2 blocks).  This
%      implementation returns the complex triangular form: it is the same
%      Schur decomposition read over the complex numbers and satisfies the
%      same identities (A = U*T*U', U'*U = I, T triangular), only the
%      representation differs.
%   3. The order of the eigenvalues on the diagonal of T follows the shifts
%      of the QR iteration, which need not coincide with the order MATLAB
%      chooses; the Schur form is not unique.

    arguments
        A
        flag = 'real'
    end
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:schur:inputMustBeSquare', 'Input matrix must be square.');
    end
    if isnumeric(flag)
        error('MATLAB:schur:unknownOption', 'Unknown option.');
    end
    if numel(flag) > 0
        if ~(strcmp(flag, 'real') || strcmp(flag, 'complex'))
            error('MATLAB:schur:unknownOption', 'Unknown option.');
        end
    end
    U = zeros(0, 0);
    T = zeros(0, 0);
    if n == 0
        return
    end
    % Work in complex arithmetic: the shifts of the QR iteration are complex
    % for a real matrix with complex conjugate pairs.
    T = A + 0i;
    U = eye(n);
    if n == 1
        return
    end
    % ---- Hessenberg reduction: A = P*H*P' with H upper Hessenberg.
    [H, P] = hess(T);
    T = H;
    U = P;
    % ---- shifted QR iteration down to triangular form.
    epsm = 2.2204460492503131e-16;
    hi = n;
    iter = 0;
    maxiter = 200 + 80 * n;
    while hi > 1
        sub = abs(T(hi, hi - 1));
        scl = abs(T(hi - 1, hi - 1)) + abs(T(hi, hi));
        if sub <= epsm * (scl + 1e-300) * 4
            T(hi, hi - 1) = 0;
            hi = hi - 1;
        else
            iter = iter + 1;
            if iter > maxiter
                error('schur:schurNoConvergence', ...
                      'The Schur decomposition failed to converge.');
            end
            a2 = T(hi - 1, hi - 1);
            b2 = T(hi - 1, hi);
            c2 = T(hi, hi - 1);
            d2 = T(hi, hi);
            disc = sqrt(((a2 - d2) / 2) ^ 2 + b2 * c2);
            mu1 = (a2 + d2) / 2 + disc;
            mu2 = (a2 + d2) / 2 - disc;
            mu = mu1;
            if abs(mu2 - d2) < abs(mu1 - d2)
                mu = mu2;
            end
            % ---- Givens QR of the Hessenberg matrix M = T(1:hi,1:hi) - mu*I
            M = T(1:hi, 1:hi) - mu * eye(hi);
            Qk = eye(n);
            for j = 1:hi - 1
                aa = M(j, j);
                bb = M(j + 1, j);
                rr = sqrt(abs(aa) ^ 2 + abs(bb) ^ 2);
                if rr > 0
                    cc = aa / rr;
                    ss = bb / rr;
                    for col = j:hi
                        x1 = M(j, col);
                        x2 = M(j + 1, col);
                        M(j, col) = conj(cc) * x1 + conj(ss) * x2;
                        M(j + 1, col) = -ss * x1 + cc * x2;
                    end
                    % Qk <- Qk*G' with G = [[conj(cc), conj(ss)],[-ss, cc]]
                    for col = 1:n
                        q1 = Qk(col, j);
                        q2 = Qk(col, j + 1);
                        Qk(col, j) = cc * q1 + ss * q2;
                        Qk(col, j + 1) = -conj(ss) * q1 + conj(cc) * q2;
                    end
                end
            end
            % Qk holds the rotations, so T <- Qk'*T*Qk = R*Qk + mu*I.
            T = Qk' * T * Qk;
            U = U * Qk;
            % Re-impose the Hessenberg profile so that rounding cannot grow
            % the coupling that the deflation test measures.
            for i = 2:hi
                for j = 1:i - 2
                    T(i, j) = 0;
                end
            end
        end
    end
    % ---- exact triangular form.
    for i = 2:n
        for j = 1:i - 1
            T(i, j) = 0;
        end
    end
    % ---- a real matrix with a real spectrum has a real Schur form.
    nrm = norm(T, 'fro');
    nrmi = norm(imag(T), 'fro');
    if isreal(A) && nrmi <= 1e-13 * (nrm + 1e-300)
        T = real(T);
        Ui = norm(imag(U), 'fro');
        if Ui <= 1e-13 * n
            U = real(U);
        end
    end
end
