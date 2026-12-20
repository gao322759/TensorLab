function [x, flag, relres, iter] = cgs(A, b, tol, maxit, M1, M2, x0)
%CGS Solve a square linear system with the conjugate gradient squared method.
%   X = CGS(A,B) solves A*X = B with the CGS method.
%   X = CGS(A,B,TOL,MAXIT,M1,M2,X0) sets tolerance (default 1e-6),
%   iteration cap (default min(N,20)), preconditioner factors (matrix,
%   default none) and initial guess (default zero).
%   [X,FLAG,RELRES,ITER] = CGS(...) also returns the convergence flag, the
%   final relative residual and the iteration count.
%
%   Algorithm (clean-room): P. Sonneveld, "CGS, a fast Lanczos-type solver
%   for nonsymmetric linear systems", SIAM J. Sci. Stat. Comput. 10(1),
%   1989, Algorithm 2 (preconditioned form); stopping test
%   ||b-A*x||/||b|| per Barrett et al., "Templates for the Solution of
%   Linear Systems", SIAM 1994.  No MathWorks sources were consulted.
%
%   See also BICG, BICGSTAB, GMRES.
arguments
    A
    b
    tol = 1e-6
    maxit = []
    M1 = []
    M2 = []
    x0 = []
end
if isa(A, 'function_handle')
    n = numel(b);
else
    [n, n] = size(A);
end
if numel(b) ~= n
    error('MATLAB:cgs:RSHsizeMatchCoeffMatrix', 'Right-hand side must be a column vector of length %d to match the coefficient matrix.', n);
end
if isempty(maxit)
    maxit = min(n, 20);
end
if isempty(x0)
    x = zeros(n, 1);
else
    x = reshape(x0, n, 1);
end
b = reshape(b, n, 1);
A2 = A;
b2 = b;
if ~isempty(M1)
    A2 = M1 \ A2;
    b2 = M1 \ b2;
end
if ~isempty(M2)
    A2 = M2 \ A2;
    b2 = M2 \ b2;
end
r = b2 - cgs_ax(A2, x, 0);
rt = r;
normb = sqrt(b' * b);
relres = 1;
flag = 1;
iter = 0;
if normb == 0
    x = zeros(n, 1);
    flag = 0;
    relres = 0;
    return;
end
rho = 1;
p = zeros(n, 1);
q = zeros(n, 1);
u = zeros(n, 1);
for k = 1:maxit
    iter = k;
    rho_new = rt' * r;
    if rho_new == 0
        flag = 3;
        break;
    end
    if k == 1
        beta = 0;
    else
        beta = rho_new / rho;
    end
    u = r + beta * q;
    p = u + beta * (q + beta * p);
    v = cgs_ax(A2, p, 0);
    denom = rt' * v;
    if denom == 0
        flag = 3;
        break;
    end
    alpha = rho_new / denom;
    q = u - alpha * v;
    uq = u + q;
    x = x + alpha * uq;
    r = r - alpha * cgs_ax(A2, uq, 0);
    rho = rho_new;
    relres = sqrt(r' * r) / normb;
    if relres < tol
        flag = 0;
        break;
    end
end
end

function y = cgs_ax(A, v, tr)
if isa(A, 'function_handle')
    y = A(v);
else
    if issparse(A)
        A = full(A);
    end
    if tr == 1
        y = A' * v;
    else
        y = A * v;
    end
end
end
