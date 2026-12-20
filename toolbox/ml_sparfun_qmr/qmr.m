function [x, flag, relres, iter] = qmr(A, b, tol, maxit, M1, M2, x0)
%QMR Solve a square linear system with the quasi-minimal residual method.
%   X = QMR(A,B) solves A*X = B with the Quasi-Minimal Residual method for
%   square, possibly nonsymmetric and complex A.  A may be a dense matrix
%   or a function handle AFUN such that AFUN(X,'notransp') returns A*X and
%   AFUN(X,'transp') returns A'*X.
%   X = QMR(A,B,TOL,MAXIT,M1,M2,X0) also sets the relative tolerance
%   (default 1e-6), the iteration cap (default min(N,20)), the left and
%   right preconditioners M1, M2 (matrices or function handles) and the
%   initial guess.  The system actually solved is
%   (M1 \ A / M2) * Y = M1 \ B with X = M2 \ Y.
%   [X,FLAG,RELRES,ITER] = QMR(...) also returns a convergence flag
%   (0 converged, 1 iteration cap, 3 breakdown) and the final relative
%   residual ||B-A*X||/||B||.
%
%   Algorithm (clean-room): the non-look-ahead Lanczos biorthogonalization
%   of R. W. Freund and N. M. Nachtigal, "QMR: a quasi-minimal residual
%   method for non-Hermitian linear systems", Numerische Mathematik 60,
%   1991, sections 2-3: the tridiagonal projection T_k = W_k'*A*V_k is
%   built from the bi-Lanczos recurrences and the iterate minimizes
%   ||beta*e1 - T_k*y||_2, solved here by an explicit least-squares solve
%   instead of Givens rotations.  No MathWorks sources were consulted.
%
%   See also BICG, LSQR, MINRES.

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
    n = numel(b);
else
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:qmr:matrixNotSquare', 'Matrix must be square.');
    end
    if issparse(A)
        A = full(A);
    end
end
if numel(b) > 1 && size(b, 1) ~= numel(b)
    error('MATLAB:qmr:RSHsizeMatchCoeffMatrix', 'The right-hand side vector B must be a column vector.');
end
b = reshape(b, numel(b), 1);
if numel(b) ~= n
    error('MATLAB:qmr:RSHsizeMatchCoeffMatrix', 'The right-hand side vector B must have %d elements.', n);
end
if isempty(tol)
    tol = 1e-6;
end
if tol < 0
    error('MATLAB:qmr:ToleranceMustBeNonNegative', 'Tolerance must be nonnegative.');
end
if isempty(maxit)
    maxit = min(n, 20);
end
if maxit < 0
    error('MATLAB:qmr:MaxIterMustBeNonNegative', 'Maximum number of iterations must be nonnegative.');
end
if isempty(x0)
    x0 = zeros(n, 1);
else
    x0 = reshape(x0, numel(x0), 1);
    if numel(x0) ~= n
        error('MATLAB:qmr:WrongInitGuessSize', 'The initial guess must have %d elements.', n);
    end
end
pre1 = ~isempty(M1);
pre2 = ~isempty(M2);

% Work in the split-preconditioned variables y with x = M2 \ y.
y = x0;
if pre2
    y = qmrv_solve(M2, x0);
end
r0 = qmrv_rhs(M1, b) - qmrv_pre(A, handle, M1, M2, y);
bnorm = sqrt(abs(b' * b));
resvec = zeros(maxit + 1, 1);
resvec(1) = sqrt(abs(r0' * r0));
x = x0;
flag = 1;
iter = 0;
relres = 1;
if bnorm == 0
    x = zeros(n, 1);
    flag = 0;
    relres = 0;
    return;
end
beta0 = sqrt(abs(r0' * r0));
if beta0 == 0
    flag = 0;
    relres = 0;
    return;
end

V = zeros(n, maxit);
W = zeros(n, maxit);
V(:, 1) = r0 / beta0;
W(:, 1) = V(:, 1);
T = zeros(maxit + 1, maxit);
beta = zeros(maxit + 1, 1);
gamma_prev = 0;

if maxit == 0
    flag = 1;
    return;
end
for j = 1:maxit
    iter = j;
    Av = qmrv_pre(A, handle, M1, M2, V(:, j));
    alpha = W(:, j)' * Av;
    vt = Av;
    if j > 1
        vt = vt - beta(j - 1) * V(:, j - 1);
    end
    vt = vt - alpha * V(:, j);
    Awt = qmrv_preadj(A, handle, M1, M2, W(:, j));
    wt = Awt - conj(alpha) * W(:, j);
    if j > 1
        wt = wt - conj(gamma_prev) * W(:, j - 1);
    end

    delta = wt' * vt;
    bj = sqrt(abs(delta));
    if bj == 0
        gj = 1;
    else
        gj = conj(delta) / bj;
    end
    beta(j) = bj;
    T(j, j) = alpha;
    if j > 1
        T(j - 1, j) = beta(j - 1);
    end
    T(j + 1, j) = bj;
    if bj ~= 0 && j < maxit
        V(:, j + 1) = vt / bj;
        W(:, j + 1) = wt / gj;
    end
    gamma_prev = gj;

    rhs = zeros(j + 1, 1);
    rhs(1) = beta0;
    Text = T(1:j + 1, 1:j);
    yy = Text \ rhs;
    y = x0;
    if pre2
        y = qmrv_solve(M2, x0);
    end
    y = y + V(:, 1:j) * yy;
    if pre2
        x = qmrv_solve(M2, y);
    else
        x = y;
    end
    r = b - qmrv_apply(A, handle, x);
    rn = sqrt(abs(r' * r));
    resvec(j + 1) = rn;
    relres = rn / bnorm;
    if relres <= tol
        flag = 0;
        resvec = resvec(1:j + 1);
        return;
    end
    if bj == 0
        flag = 3;
        resvec = resvec(1:j + 1);
        return;
    end
end
if maxit > 0
    resvec = resvec(1:maxit + 1);
end

end

function y = qmrv_apply(A, handle, v)
%QMR_AX Apply the unpreconditioned operator to v.
if handle
    y = A(v, 'notransp');
else
    y = A * v;
end
y = reshape(y, numel(y), 1);
end

function y = qmrv_pre(A, handle, M1, M2, v)
%QMR_AP Apply M1 \ A / M2 to v.
t = v;
if ~isempty(M2)
    t = qmrv_solve(M2, t);
end
t = qmrv_apply(A, handle, t);
if ~isempty(M1)
    t = qmrv_solve(M1, t);
end
y = reshape(t, numel(t), 1);
end

function y = qmrv_preadj(A, handle, M1, M2, v)
%QMR_APB Apply the adjoint of M1 \ A / M2 to v.
t = v;
if ~isempty(M1)
    t = qmrv_solveadj(M1, t);
end
t = qmrv_applyadj(A, handle, t);
if ~isempty(M2)
    t = qmrv_solveadj(M2, t);
end
y = reshape(t, numel(t), 1);
end

function y = qmrv_applyadj(A, handle, v)
%QMR_AXB Apply A' to v.
if handle
    y = A(v, 'transp');
else
    y = A' * v;
end
y = reshape(y, numel(y), 1);
end

function z = qmrv_solve(M, v)
%QMR_MP Apply M \ v.
if isa(M, 'function_handle')
    z = M(v);
else
    z = full(M) \ v;
end
z = reshape(z, numel(z), 1);
end

function z = qmrv_solveadj(M, v)
%QMR_MPA Apply the adjoint of M \ v, i.e. (M') \ v.
if isa(M, 'function_handle')
    z = M(v);
else
    z = full(M)' \ v;
end
z = reshape(z, numel(z), 1);
end

function y = qmrv_rhs(M1, b)
%QMR_PB Apply M1 \ b to the right-hand side.
if isempty(M1)
    y = b;
else
    y = qmrv_solve(M1, b);
end
y = reshape(y, numel(y), 1);
end
