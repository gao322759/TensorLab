function [x, flag, relres, iter, resvec, lsvec] = lsqr(A, b, tol, maxit, M1, M2, x0)
%LSQR Solve a rectangular system with the LSQR method.
%   X = LSQR(A,B) solves the least-squares problem min ||B - A*X|| using
%   the LSQR algorithm; when the system is underdetermined the minimum-norm
%   solution is returned.  A may be a dense matrix or a function handle
%   AFUN such that AFUN(X,'notransp') returns A*X and AFUN(X,'transp')
%   returns A'*X.
%   X = LSQR(A,B,TOL,MAXIT,M1,M2,X0) also sets the relative tolerance
%   (default 1e-6), the iteration cap (default min(M,N)), the least-squares
%   preconditioner M = M1*M2 (the given factors are inverted, so [] means
%   no preconditioning) and the initial guess.
%   [X,FLAG,RELRES,ITER,RESVEC,LSVEC] = LSQR(...) also returns a
%   convergence flag (0 converged, 1 iteration cap), the final relative
%   residual ||B-A*X||/||B||, the iteration count, the residual norms at
%   each step (length ITER+1) and the corresponding normal-equation
%   residual norm estimates.
%
%   Algorithm (clean-room): the Golub-Kahan bidiagonalization based LSQR
%   of C. C. Paige and M. A. Saunders, "LSQR: An algorithm for sparse
%   linear equations and sparse least squares", ACM TOMS 8(1), 1982,
%   section 3 (recurrences for x, w, phibar and the stopping rules of
%   section 5), with the preconditioned form of section 6.  No MathWorks
%   sources were consulted.
%
%   See also MINRES, QMR, SPAUGMENT.

arguments
    A
    b
    tol = []
    maxit = []
    M1 = []
    M2 = []
    x0 = []
end

handle = isa(A, 'function_handle');
if handle
    m = numel(b);
    n = m;
else
    [m, n] = size(A);
end
if numel(b) > 1 && size(b, 1) ~= numel(b)
    error('MATLAB:lsqr:RSHsizeMatchCoeffMatrix', 'The right-hand side vector B must be a column vector.');
end
b = reshape(b, numel(b), 1);
if numel(b) ~= m
    error('MATLAB:lsqr:RSHsizeMatchCoeffMatrix', 'The right-hand side vector B must have %d elements.', m);
end
if ~handle && issparse(A)
    Af = full(A);
else
    Af = A;
end
if isempty(tol)
    tol = 1e-6;
end
if tol < 0
    error('MATLAB:lsqr:ToleranceMustBeNonNegative', 'Tolerance must be nonnegative.');
end
if isempty(maxit)
    maxit = min(m, n);
end
if maxit < 0
    error('MATLAB:lsqr:MaxIterMustBeNonNegative', 'Maximum number of iterations must be nonnegative.');
end
if isempty(x0)
    x = zeros(n, 1);
else
    x = reshape(x0, numel(x0), 1);
    if numel(x) ~= n
        error('MATLAB:lsqr:WrongInitGuessSize', 'The initial guess must have %d elements.', n);
    end
end
pre = 0;
if ~isempty(M1) || ~isempty(M2)
    pre = 1;
end

% LSQR runs in the preconditioned variable y with x = M \ y, M = M1*M2.
y = x;
if pre == 1
    y = lsqrv_mtimes(M1, M2, x);
end
r0 = b - lsqrv_apply(Af, handle, x, 0);
beta = lsqrv_norm(r0);
if beta > 0
    u = r0 / beta;
else
    u = r0;
end
v = lsqrv_apply(Af, handle, u, 1);
if pre == 1
    v = lsqrv_minv(M1, M2, v);
end
alfa = lsqrv_norm(v);
if alfa > 0
    v = v / alfa;
end

w = v;
phibar = beta;
rhobar = alfa;
bnorm = lsqrv_norm(b);
resvec = zeros(maxit + 1, 1);
lsvec = zeros(maxit + 1, 1);
resvec(1) = beta;
lsvec(1) = alfa * beta;
anorm = 0;
flag = 1;
iter = 0;
relres = 1;
if bnorm == 0
    x = zeros(n, 1);
    flag = 0;
    relres = 0;
    return;
end

if maxit == 0
    flag = 1;
    return;
end
for it = 1:maxit
    iter = it;
    p = v;
    if pre == 1
        p = lsqrv_minv(M1, M2, v);
    end
    u = lsqrv_apply(Af, handle, p, 0) - alfa * u;
    beta = lsqrv_norm(u);
    if beta > 0
        u = u / beta;
    end
    t = lsqrv_apply(Af, handle, u, 1);
    if pre == 1
        t = lsqrv_minv(M1, M2, t);
    end
    v = t - beta * v;
    alfa = lsqrv_norm(v);
    if alfa > 0
        v = v / alfa;
    end

    rho = sqrt(rhobar * rhobar + beta * beta);
    cs = rhobar / rho;
    sn = beta / rho;
    theta = sn * alfa;
    rhobar = -cs * alfa;
    phi = cs * phibar;
    phibar = sn * phibar;
    y = y + (phi / rho) * w;
    w = v - (theta / rho) * w;
    if pre == 1
        x = lsqrv_minv(M1, M2, y);
    else
        x = y;
    end

    anorm = sqrt(anorm * anorm + alfa * alfa + beta * beta + rhobar * rhobar);
    rnorm = phibar;
    arnorm = alfa * abs(sn * phi);
    resvec(it + 1) = rnorm;
    lsvec(it + 1) = arnorm;
    relres = rnorm / bnorm;
    if relres <= tol
        flag = 0;
        resvec = resvec(1:it + 1);
        lsvec = lsvec(1:it + 1);
        return;
    end
    if arnorm <= tol * anorm * rnorm
        flag = 0;
        resvec = resvec(1:it + 1);
        lsvec = lsvec(1:it + 1);
        return;
    end
    if arnorm == 0
        flag = 0;
        resvec = resvec(1:it + 1);
        lsvec = lsvec(1:it + 1);
        return;
    end
end
if maxit > 0
    resvec = resvec(1:maxit + 1);
    lsvec = lsvec(1:maxit + 1);
end

end

function y = lsqrv_apply(A, handle, v, tr)
%LSQR_AX Apply A (tr=0) or A' (tr=1) to the vector v.
if handle
    if tr == 1
        y = A(v, 'transp');
    else
        y = A(v, 'notransp');
    end
else
    if tr == 1
        y = A' * v;
    else
        y = A * v;
    end
end
y = reshape(y, numel(y), 1);
end

function z = lsqrv_minv(M1, M2, v)
%LSQR_MI Apply M \ v with M = M1*M2 (the factors are used as inverses).
z = v;
if ~isempty(M2)
    if isa(M2, 'function_handle')
        z = M2(z);
    else
        z = full(M2) \ z;
    end
end
if ~isempty(M1)
    if isa(M1, 'function_handle')
        z = M1(z);
    else
        z = full(M1) \ z;
    end
end
z = reshape(z, numel(z), 1);
end

function y = lsqrv_mtimes(M1, M2, v)
%LSQR_MM Apply M*v with M = M1*M2 (used to map the initial guess to y-space).
y = v;
if ~isempty(M1)
    if isa(M1, 'function_handle')
        y = M1(y);
    else
        y = full(M1) * full(M2) * y;
        return;
    end
end
if ~isempty(M2)
    if isa(M2, 'function_handle')
        y = M2(y);
    else
        y = full(M2) * y;
    end
end
end

function nrm = lsqrv_norm(v)
%LSQR_NORM Euclidean norm of a column vector (real or complex).
nrm = sqrt(sum(abs(v) .^ 2));
end
