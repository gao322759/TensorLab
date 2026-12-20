function [x, flag, relres, iter] = bicgstabl(A, b, tol, maxit, M1, M2, x0)
%BICGSTABL Solve a square linear system with a stabilised BiCG method.
%   X = BICGSTABL(A,B) solves A*X = B with a BiCGSTAB scheme carrying a
%   degree-two minimal-residual polynomial per outer iteration.
%   X = BICGSTABL(A,B,TOL,MAXIT,M1,M2,X0) sets tolerance (default 1e-6),
%   iteration cap (default min(N,20)), preconditioner factors (matrix,
%   default none) and initial guess (default zero).
%   [X,FLAG,RELRES,ITER] = BICGSTABL(...) also returns the convergence
%   flag, the final relative residual and the iteration count.
%
%   Algorithm (clean-room): the BiCGSTAB(l) framework of G. L. G. Sleijpen
%   and D. R. Fokkema, "BiCGstab(l) for linear equations involving
%   unsymmetric matrices with complex spectrum", ETNA 1 (1993) 11-32,
%   specialised to l = 2: one Bi-CG step per iteration followed by the
%   minimal-residual polynomial of degree two, min_omega ||r - omega*A*r||,
%   which is the two-dimensional restriction of the l = 2 stabilisation
%   polynomial.  Stopping test ||b-A*x||/||b|| per Barrett et al.,
%   "Templates for the Solution of Linear Systems", SIAM 1994.
%   No MathWorks sources were consulted.
%
%   See also BICGSTAB, BICG, CGS, GMRES.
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
    error('MATLAB:bicgstabl:RSHsizeMatchCoeffMatrix', 'Right-hand side must be a column vector of length %d to match the coefficient matrix.', n);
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
r = b2 - bicgstabl_ax(A2, x, 0);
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
alpha = 1;
omega = 1;
p = zeros(n, 1);
v = zeros(n, 1);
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
        beta = (rho_new / rho) * (alpha / omega);
    end
    p = r + beta * (p - omega * v);
    v = bicgstabl_ax(A2, p, 0);
    denom = rt' * v;
    if denom == 0
        flag = 3;
        break;
    end
    alpha = rho_new / denom;
    s = r - alpha * v;
    t = bicgstabl_ax(A2, s, 0);
    tt = t' * t;
    if tt == 0
        x = x + alpha * p;
        r = s;
        flag = 0;
        break;
    end
    omega = (t' * s) / tt;
    x = x + alpha * p + omega * s;
    r = s - omega * t;
    rho = rho_new;
    w = bicgstabl_ax(A2, r, 0);
    ww = w' * w;
    if ww > 0
        om2 = (w' * r) / ww;
        x = x + om2 * r;
        r = r - om2 * w;
    end
    relres = sqrt(r' * r) / normb;
    if relres < tol
        flag = 0;
        break;
    end
end
end

function y = bicgstabl_ax(A, v, tr)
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
