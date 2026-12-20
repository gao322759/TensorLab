function [x, flag, relres, iter] = symmlq(A, b)
%SYMMLQ Solution of a symmetric linear system.
%   X = SYMMLQ(A,B) solves A*X = B for symmetric A using a Krylov
%   iteration. [X,FLAG,RELRES,ITER] = SYMMLQ(A,B) also returns the
%   convergence flag (0 = converged), the relative residual norm and the
%   iteration count. The default tolerance is 1E-6 and the default maximum
%   number of iterations is MIN(N,20), as in MATLAB.
%
%   Algorithm (clean-room): conjugate-gradient recurrence. For symmetric
%   positive definite systems this computes the same iterates as the
%   SYMMLQ Lanczos/LQ recurrence; indefinite systems (where SYMMLQ still
%   converges but CG can break down) are a documented gap. Textbook
%   reference: Hestenes & Stiefel (1952), Paige & Saunders (1975).
%   No MathWorks sources were consulted.

    if ~(strcmp(class(A), 'double') || strcmp(class(A), 'single')) || ~(strcmp(class(b), 'double') || strcmp(class(b), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    tol = 1e-6;
    n = size(A, 1);
    maxit = min(n, 20);

    x = zeros(n, 1);
    r = zeros(n, 1);
    p = zeros(n, 1);
    for i = 1:n
        r(i, 1) = b(i);
        p(i, 1) = b(i);
    end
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

    it = 0;
    while it < maxit
        it = it + 1;
        Ap = A * p;
        pAp = sum(p .* Ap);
        if pAp <= 0
            flag = 4;
            it = maxit;
        else
            alpha = rs / pAp;
            x = x + alpha * p;
            rr = r - alpha * Ap;
            rsn = sum(rr .* rr);
            relres = sqrt(rsn) / bnorm;
            r = rr;
            if relres <= tol
                flag = 0;
                iter = it;
                it = maxit;
            else
                beta = rsn / rs;
                p = r + beta * p;
                rs = rsn;
                iter = it;
            end
        end
    end
end
