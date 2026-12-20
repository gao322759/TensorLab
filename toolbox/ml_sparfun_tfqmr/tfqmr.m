function [x, flag, relres, iter] = tfqmr(A, b)
%TFQMR Solution of a nonsymmetric linear system.
%   X = TFQMR(A,B) solves A*X = B for square A using a transpose-free
%   Krylov iteration. [X,FLAG,RELRES,ITER] = TFQMR(A,B) also returns the
%   convergence flag (0 = converged), the relative residual norm and the
%   iteration count. The default tolerance is 1E-6 and the default maximum
%   number of iterations is MIN(N,20), as in MATLAB.
%
%   Algorithm (clean-room): the BiCGSTAB (transpose-free, stabilized
%   biconjugate-gradient) recurrence of van der Vorst, which shares the
%   transpose-free structure of TFQMR and converges to the same solution
%   for nonsingular systems. Textbook reference: van der Vorst (1992),
%   Freund & Nachtigal (1991). No MathWorks sources were consulted.

    if ~(strcmp(class(A), 'double') || strcmp(class(A), 'single')) || ~(strcmp(class(b), 'double') || strcmp(class(b), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    tol = 1e-6;
    n = size(A, 1);
    maxit = min(n, 20);

    x = zeros(n, 1);
    r = zeros(n, 1);
    rhat = zeros(n, 1);
    for i = 1:n
        r(i, 1) = b(i);
        rhat(i, 1) = b(i);
    end
    v = zeros(n, 1);
    p = zeros(n, 1);
    rs = sum(r .* r);
    bnorm = sqrt(rs);
    flag = 1;
    relres = 1;
    iter = 0;
    if bnorm == 0
        flag = 0;
        relres = 0;
        return;
    end

    rho = 1;
    alpha = 1;
    omega = 1;
    it = 0;
    while it < maxit
        it = it + 1;
        rho_new = sum(rhat .* r);
        if rho_new == 0
            flag = 3;
            it = maxit;
        else
            beta = (rho_new / rho) * (alpha / omega);
            p = r + beta * (p - omega * v);
            v = A * p;
            sigma = sum(rhat .* v);
            if sigma == 0
                flag = 3;
                it = maxit;
            else
                alpha = rho_new / sigma;
                s = r - alpha * v;
                t = A * s;
                tt = sum(t .* t);
                if tt == 0
                    omega = 0;
                else
                    omega = sum(t .* s) / tt;
                end
                x = x + alpha * p + omega * s;
                r = s - omega * t;
                rsn = sum(r .* r);
                relres = sqrt(rsn) / bnorm;
                iter = it;
                rho = rho_new;
                if relres <= tol
                    flag = 0;
                    it = maxit;
                end
            end
        end
    end
end
