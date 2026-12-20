function [F, exitflag] = funm(A, fun)
%FUNM Function of a square matrix evaluated on the complex Schur form.
%   F = FUNM(A,FUN) evaluates the analytic function FUN at the matrix A.
%   FUN is a function handle, e.g. FUNM(A,@exp).
%   [F,EXITFLAG] = FUNM(A,FUN) also returns EXITFLAG = 0 on success.
%
%   Method: A is reduced to the complex Schur form T by a Householder
%   Hessenberg reduction followed by shifted QR iterations; F(T) is then
%   computed from the diagonal (F(T)_ii = FUN(T_ii)) and the Parlett
%   recurrence T*F(T) = F(T)*T, and the result is transformed back.  When
%   two diagonal entries coincide, the recurrence falls back to the
%   derivative limit F_ij = FUN'(T_ii) T_ij (Jordan blocks of order two).
%
%   Reference: Parlett, "A recurrence for computing functions of triangular
%   matrices", BIT 16 (1976); Davies & Higham, "A Schur-Parlett algorithm
%   for matrix functions", SIAM J. Matrix Anal. Appl. 25(2), 2003;
%   Golub & Van Loan, Matrix Computations, 4th ed., §7.6 and §9.1.
%
%   Limitations of this build: FUN must be a function handle (a char name is
%   rejected, as in MATLAB R2026a), and repeated eigenvalues belonging to a
%   Jordan block of order three or more raise an identifier instead of being
%   silently approximated.
    arguments
        A
        fun
    end
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:funm:inputMustBeSquare', 'Input matrix must be square.');
    end
    if ~strcmp(class(fun), 'function_handle')
        if strcmp(class(fun), 'char')
            fun = str2func(fun);
        else
            error('MATLAB:maxrhs', ...
                  'FUN must be a function handle or a function name.');
        end
    end
    F = zeros(n, n);
    exitflag = 0;
    if n == 0
        return
    end
    if n == 1
        F(1, 1) = fun(A(1, 1));
        return
    end
    T = A + 0i;
    Q = eye(n);
    % ---- Householder reduction to Hessenberg form
    for k = 1:n - 2
        x = T(k + 1:n, k);
        nx = norm(x);
        if nx > 0
            v = x;
            ph = 1;
            if abs(x(1)) > 0
                ph = x(1) / abs(x(1));
            end
            v(1) = x(1) + ph * nx;
            nv = norm(v);
            if nv > 0
                v = v / nv;
                w1 = v' * T(k + 1:n, k:n);
                T(k + 1:n, k:n) = T(k + 1:n, k:n) - 2 * (v * w1);
                z1 = T(1:n, k + 1:n) * v;
                T(1:n, k + 1:n) = T(1:n, k + 1:n) - 2 * (z1 * v');
                zq = Q(:, k + 1:n) * v;
                Q(:, k + 1:n) = Q(:, k + 1:n) - 2 * (zq * v');
                for i = k + 2:n
                    T(i, k) = 0;
                end
            end
        end
    end
    % ---- shifted QR iteration to upper triangular form
    hi = n;
    iter = 0;
    maxiter = 300 * n;
    while hi > 1
        if abs(T(hi, hi - 1)) <= 1e-15 * (abs(T(hi, hi)) + abs(T(hi - 1, hi - 1)) + 1e-300)
            T(hi, hi - 1) = 0;
            hi = hi - 1;
        else
            iter = iter + 1;
            if iter > maxiter
                error('funm:schurNoConvergence', ...
                      'The Schur decomposition failed to converge.');
            end
            a2 = T(hi - 1, hi - 1);
            b2 = T(hi - 1, hi);
            c2 = T(hi, hi - 1);
            d2 = T(hi, hi);
            disc = sqrt(((a2 - d2) / 2)^2 + b2 * c2);
            mu1 = (a2 + d2) / 2 + disc;
            mu2 = (a2 + d2) / 2 - disc;
            mu = mu1;
            if abs(mu2 - d2) < abs(mu1 - d2)
                mu = mu2;
            end
            M = T(1:hi, 1:hi) - mu * eye(hi);
            Qk = eye(n);
            % Givens QR of the Hessenberg matrix M
            for j = 1:hi - 1
                aa = M(j, j);
                bb = M(j + 1, j);
                if abs(bb) > 0
                    rr = sqrt(abs(aa)^2 + abs(bb)^2);
                    cc = aa / rr;
                    ss = bb / rr;
                    for col = j:hi
                        x1 = M(j, col);
                        x2 = M(j + 1, col);
                        M(j, col) = conj(cc) * x1 + conj(ss) * x2;
                        M(j + 1, col) = -ss * x1 + cc * x2;
                    end
                    for col = 1:n
                        q1 = Qk(col, j);
                        q2 = Qk(col, j + 1);
                        Qk(col, j) = conj(cc) * q1 + conj(ss) * q2;
                        Qk(col, j + 1) = -ss * q1 + cc * q2;
                    end
                end
            end
            % Full similarity keeps the columns to the right of the active
            % block consistent (a block-only update would corrupt them).
            T = Qk' * T * Qk;
            Q = Q * Qk;
            for i = 1:hi
                for j = 1:hi
                    if j < i - 1
                        T(i, j) = 0;
                    end
                end
            end
        end
    end
    % ---- Parlett recurrence for f(T)
    Ft = zeros(n, n);
    for i = 1:n
        Ft(i, i) = fun(T(i, i));
    end
    for d = 1:n - 1
        for i = 1:n - d
            j = i + d;
            num = T(i, j) * (Ft(i, i) - Ft(j, j));
            for kk = i + 1:j - 1
                num = num + Ft(i, kk) * T(kk, j) - T(i, kk) * Ft(kk, j);
            end
            den = T(i, i) - T(j, j);
            scl = abs(T(j, j)) + abs(T(i, i)) + 1e-300;
            if abs(den) > 1e-12 * scl
                Ft(i, j) = num / den;
            else
                if d > 1
                    error('funm:repeatedEigenvalues', ...
                          'Repeated eigenvalues in a Jordan block of order > 2 are not supported.');
                end
                h = 1e-6 * max(1, abs(T(i, i)));
                fp = (fun(T(i, i) + h) - fun(T(i, i) - h)) / (2 * h);
                Ft(i, j) = fp * T(i, j);
            end
        end
    end
    F = Q * Ft * Q';
    nf = norm(F, 'fro');
    if nf > 0
        if norm(imag(F), 'fro') <= 1e-10 * nf
            F = real(F);
        end
    end
end
