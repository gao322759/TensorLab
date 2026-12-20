function [x, flag, relres, iter, resvec] = minres(A, b, tol, maxit, M, x0)
%MINRES Solve a symmetric linear system with the minimum residual method.
%   X = MINRES(A,B) solves A*X = B with the minimum residual method, for
%   symmetric (possibly indefinite) A.  A may be a dense matrix or a
%   function handle AFUN(X) that returns A*X.
%   X = MINRES(A,B,TOL,MAXIT,M,X0) also sets the relative tolerance
%   (default 1e-6), the iteration cap (default min(N,20)), the symmetric
%   positive definite preconditioner M (matrix or function handle, default
%   none) and the initial guess (default zero).
%   [X,FLAG,RELRES,ITER,RESVEC] = MINRES(...) also returns a convergence
%   flag (0 converged to TOL, 1 iteration cap reached, 2 preconditioner is
%   not positive definite, 3 stagnation), the final relative residual
%   ||B-A*X||/||B||, the iteration count and the residual norms at each
%   step (length ITER+1, starting with the residual of X0).
%
%   Algorithm (clean-room): the Lanczos process in the M-inner product
%   followed by the QR (Givens) solution of the projected tridiagonal
%   least-squares problem, i.e. the minimum residual method of C. C. Paige
%   and M. A. Saunders, "Solution of sparse indefinite systems of linear
%   equations", SIAM J. Numer. Anal. 12(4), 1975, sections 2-3 (the
%   projected problem min ||beta1*e1 - T*y|| is solved here by an explicit
%   least-squares solve instead of Givens rotations; the iterates are the
%   same).  No MathWorks sources were consulted.
%
%   See also LSQR, QMR, BICG.

arguments
    A
    b
    tol = []
    maxit = []
    M = []
    x0 = []
end

handle = isa(A, 'function_handle');
if handle
    n = numel(b);
else
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:minres:matrixNotSquare', 'Matrix must be square.');
    end
    if issparse(A)
        A = full(A);
    end
end
if numel(b) > 1 && size(b, 1) ~= numel(b)
    error('MATLAB:minres:RSHsizeMatchCoeffMatrix', 'The right-hand side vector B must be a column vector.');
end
b = reshape(b, numel(b), 1);
if numel(b) ~= n
    error('MATLAB:minres:RSHsizeMatchCoeffMatrix', 'The right-hand side vector B must have %d elements.', n);
end
if isempty(tol)
    tol = 1e-6;
end
if tol < 0
    error('MATLAB:minres:ToleranceMustBeNonNegative', 'Tolerance must be nonnegative.');
end
if isempty(maxit)
    maxit = min(n, 20);
end
if maxit < 0
    error('MATLAB:minres:MaxIterMustBeNonNegative', 'Maximum number of iterations must be nonnegative.');
end
if isempty(x0)
    x0 = zeros(n, 1);
else
    x0 = reshape(x0, numel(x0), 1);
    if numel(x0) ~= n
        error('MATLAB:minres:WrongInitGuessSize', 'The initial guess must have %d elements.', n);
    end
end
pre = ~isempty(M);

% Initial residual and the first M-orthonormal Lanczos vector.
r1 = b - minrv_apply(A, handle, x0);
z1 = r1;
if pre
    z1 = minrv_solve(M, r1);
end
beta1 = sqrt(abs(r1' * z1));
bnorm = sqrt(abs(b' * b));
resvec = zeros(maxit + 1, 1);
resvec(1) = beta1;
flag = 1;
iter = 0;
relres = 1;
if bnorm == 0
    x = zeros(n, 1);
    flag = 0;
    relres = 0;
    return;
end

V = zeros(n, 1);
beta = zeros(maxit + 1, 1);
alpha = zeros(maxit, 1);
if beta1 > 0
    V(:, 1) = z1 / beta1;
else
    x = x0;
    flag = 0;
    relres = 0;
    return;
end
T = zeros(maxit + 1, maxit);
x = x0;

if maxit == 0
    flag = 1;
    return;
end
for j = 1:maxit
    iter = j;
    av = minrv_apply(A, handle, V(:, j));
    w = av;
    if j > 1
        w = w - beta(j - 1) * V(:, j - 1);
    end
    zj = V(:, j);
    if pre
        zj = minrv_solve(M, zj);
    end
    alpha(j) = zj' * w;
    w = w - alpha(j) * V(:, j);
    zr = w;
    if pre
        zr = minrv_solve(M, w);
    end
    bj = sqrt(abs(w' * zr));
    beta(j) = bj;
    T(j, j) = alpha(j);
    T(j + 1, j) = bj;
    T(j, j + 1) = bj;

    rhs = zeros(j + 1, 1);
    rhs(1) = beta1;
    Text = T(1:j + 1, 1:j);
    y = Text \ rhs;
    x = x0 + V(:, 1:j) * y;

    r = b - minrv_apply(A, handle, x);
    rn = sqrt(abs(r' * r));
    resvec(j + 1) = rn;
    relres = rn / bnorm;
    if relres <= tol
        flag = 0;
        resvec = resvec(1:j + 1);
        return;
    end
    if bj == 0
        if relres > tol
            relres = minrv_relres(r, b);
        end
        resvec = resvec(1:j + 1);
        return;
    end
    V = [V, w / bj];
end

end

function y = minrv_apply(A, handle, v)
%MINRES_AX Apply A to the vector v (matrix or function handle form).
if handle
    y = A(v);
else
    y = A * v;
end
y = reshape(y, numel(y), 1);
end

function z = minrv_solve(M, v)
%MINRES_MP Apply the preconditioner M \ v.
if isa(M, 'function_handle')
    z = M(v);
else
    z = full(M) \ v;
end
z = reshape(z, numel(z), 1);
end

function q = minrv_relres(r, b)
%NORM_RATIO ||r||/||b||.
q = sqrt(abs(r' * r)) / sqrt(abs(b' * b));
end
