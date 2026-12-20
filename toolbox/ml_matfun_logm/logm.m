function [L, exitflag] = logm(A)
%LOGM Principal matrix logarithm.
%   L = LOGM(A) is the principal matrix logarithm of the square matrix A,
%   that is, the matrix whose matrix exponential is A and whose eigenvalues
%   lie in the strip -pi < Im(lambda) <= pi.
%   [L,EXITFLAG] = LOGM(A) also returns EXITFLAG = 0 when the algorithm
%   succeeded.
%
%   Method: the Schur-Parlett algorithm shared with FUNM in this toolbox
%   (A is reduced to complex Schur form, LOG is evaluated at the diagonal
%   entries and the off-diagonal part is recovered from the Parlett
%   recurrence).  Inputs whose Schur form contains a Jordan block of order
%   three or more raise an identifier inside FUNM; those are handled here by
%   inverse scaling and squaring: A is repeatedly replaced by its principal
%   square root (Denman-Beavers iteration) until it is close to the identity,
%   LOG(I+E) is then summed from the Taylor series and the result is scaled
%   back by 2^s.
%
%   Reference: N. J. Higham, "Functions of Matrices: Theory and Computation",
%   SIAM, 2008, ch. 11 (Schur-Parlett algorithm, inverse scaling and
%   squaring); B. N. Parlett, "A recurrence for computing functions of
%   triangular matrices", BIT 16 (1976), 59-65; P. I. Davies and N. J. Higham,
%   "A Schur-Parlett algorithm for computing matrix functions", SIAM J. Matrix
%   Anal. Appl. 25(2) (2003), 464-485; E. D. Denman and A. N. Beavers,
%   "The matrix sign function and computations in systems", Appl. Math.
%   Comput. 2 (1976), 63-94.
%
%   Difference from MATLAB: a matrix with a zero eigenvalue has no matrix
%   logarithm; MATLAB extends LOGM to that case and returns -Inf or NaN
%   entries, while this implementation raises 'logm:singularMatrix'.

    [m, n] = size(A);
    if m ~= n
        error('MATLAB:logm:inputMustBeSquare', 'Input matrix must be square.');
    end
    exitflag = 0;
    if n == 0
        L = zeros(0, 0);
        return
    end
    if n == 1
        L = log(A(1, 1));
        return
    end
    if rank(A) < n
        error('logm:singularMatrix', ...
              'Matrix logarithm of a singular matrix does not exist.');
    end
    % ---- Schur-Parlett path (distinct eigenvalues, 2x2 Jordan blocks)
    L = zeros(n, n);
    ok = 0;
    try
        L = funm(A, @log);
        ok = 1;
    catch
        ok = 0;
    end
    if ok == 0
        L = logm_scaled(A);
        ni = norm(imag(L), 'fro');
        if ni <= 1e-12 * (1 + norm(real(L), 'fro'))
            L = real(L);
        end
    end
end

function X = logm_scaled(A)
%LOGM_SCALED Inverse scaling and squaring with Denman-Beavers square roots.
    n = size(A, 1);
    I = eye(n);
    X = A + 0i;
    s = 0;
    while norm(X - I, 'inf') > 1e-2 && s < 30
        % ---- principal square root of X by the Denman-Beavers iteration
        Tt = X;
        Yt = I;
        for it = 1:80
            TT = (Tt + inv(Yt)) / 2;
            YY = (Yt + inv(Tt)) / 2;
            diff = norm(TT - Tt, 'inf');
            Tt = TT;
            Yt = YY;
            if diff <= 1e-14 * norm(Tt, 'inf')
                break
            end
        end
        X = Tt;
        s = s + 1;
    end
    % ---- log(I + E) by its Taylor series, E = X - I small
    E = X - I;
    term = E;
    S = E;
    sg = -1;
    k = 1;
    done = 0;
    while k < 80 && done == 0
        k = k + 1;
        term = term * E;
        S = S + sg * term / k;
        sg = -sg;
        if norm(term, 'fro') <= 1e-17 * (1 + norm(S, 'fro'))
            done = 1;
        end
    end
    X = (2^s) * S;
end
