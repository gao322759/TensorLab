function P = legendre(n, x)
%LEGENDRE Associated Legendre functions.
%   P = LEGENDRE(N,X) returns a matrix of size (N+1)-by-NUMEL(X) whose
%   row M+1 contains the associated Legendre function P_N^M(X) of degree N
%   and order M (M = 0..N) for each element of X, including the
%   Condon-Shortley phase (-1)^M. Row 1 is therefore the Legendre
%   polynomial P_N(X).
%
%   Algorithm (clean-room): the standard three-term recurrences
%   P_M^M = -(2M-1) SQRT(1-X^2) P_{M-1}^{M-1},
%   P_{M+1}^M = (2M+1) X P_M^M,
%   P_L^M = ((2L-1) X P_{L-1}^M - (L+M-1) P_{L-2}^M) / (L-M)
%   (Abramowitz & Stegun 8.5.1-8.5.3). No MathWorks sources were
%   consulted.
%
%   See also GAMMA.

    if ~(strcmp(class(n), 'double') || strcmp(class(n), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if numel(n) ~= 1 || ~isreal(n) || n < 0 || n ~= floor(n)
        error('MATLAB:legendre:NArg', 'N must be a nonnegative integer scalar.');
    end
    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    nx = numel(x);
    P = zeros(n + 1, nx);
    dm = zeros(1, n + 2);
    for k = 1:nx
        xk = real(x(k));
        sq = sqrt(1 - xk * xk);

        % Diagonal terms P_M^M.
        dm(1) = 1;
        for m = 1:n
            dm(m + 1) = -(2 * m - 1) * sq * dm(m);
        end

        % Row M+1 holds P_N^M: recur upward in L from M to N.
        for m = 0:n
            if m == n
                P(m + 1, k) = dm(m + 1);
            else
                pprev = dm(m + 1);
                pcur = (2 * m + 1) * xk * pprev;
                for l = m+2:n
                    pnext = ((2 * l - 1) * xk * pcur - (l + m - 1) * pprev) / (l - m);
                    pprev = pcur;
                    pcur = pnext;
                end
                P(m + 1, k) = pcur;
            end
        end
    end
end
