function [C, V, W, IT] = normest1(A, t, X0)
%NORMEST1 Estimate of the 1-norm of a square matrix by block power iteration.
%   C = NORMEST1(A) returns an estimate of norm(A,1) for the square matrix A.
%   A may also be a function handle AFUN such that AFUN(FLAG,X) returns
%   AFUN('dim')  - the order N,
%   AFUN('real') - 1 if A is real, 0 otherwise,
%   AFUN('notransp',X) - A*X,
%   AFUN('transp',X)   - A'*X.
%   C = NORMEST1(A,T) uses T columns in the iteration block (default 2); T
%   must not exceed the order N.
%   C = NORMEST1(A,T,X0) uses the starting block X0 (N-by-T, columns of unit
%   1-norm).
%   [C,V,W] = NORMEST1(...) also returns V and W with W = A*V and
%   norm(W,1) = C*norm(V,1).
%   [C,V,W,IT] = NORMEST1(...) also returns IT(1) = number of iterations and
%   IT(2) = number of matrix products.
%
%   Method: the block 1-norm power method.  For a block X of unit 1-norm
%   columns, est = norm(A*X,1) is a lower bound for norm(A,1); the dual
%   information Z = A'*sign(A*X) identifies the column of A with the largest
%   1-norm, and that column replaces the worst column of the block.  As in
%   MATLAB, matrices of order N <= 4 (or T >= N) are handled exactly.
%
%   Reference: N. J. Higham and F. Tisseur, "A block algorithm for matrix
%   1-norm estimation, with an application to 1-norm pseudospectra", SIAM J.
%   Matrix Anal. Appl. 21(4) (2000), 1185-1201.

    arguments
        A
        t = []
        X0 = []
    end
    isfun = 0;
    if strcmp(class(A), 'function_handle')
        isfun = 1;
        n = A('dim');
    else
        [r, c] = size(A);
        if r ~= c
            error('normest1:squareMatrix', 'Input matrix must be square.');
        end
        n = r;
    end
    if ~isreal(n) || numel(n) ~= 1 || n < 0
        error('MATLAB:normest1:dimOutOfRange', ...
              'Dimension returned by AFUN must be a nonnegative integer.');
    end
    n = round(n);
    if n == 0
        C = 0; V = zeros(0, 1); W = zeros(0, 1); IT = [0; 0];
        return
    end
    % ---------------------------------------------------------------- block size
    targ = t;
    tb = 2;
    if ~isempty(targ)
        if ~isreal(targ) || numel(targ) ~= 1
            error('MATLAB:normest1:TNonScalar', 'T must be a scalar.');
        end
        if abs(targ) > n
            error('MATLAB:normest1:TOutOfRange', ...
                  'T must not exceed the order N of the matrix.');
        end
        tb = round(abs(targ));
        if tb < 1
            tb = 1;
        end
    end
    t = tb;
    % ---------------------------------------------------------------- starting block
    X = zeros(n, t);
    if ~isempty(X0)
        [rx, cx] = size(X0);
        if rx ~= n || cx ~= t
            error('MATLAB:normest1:X0Size', ...
                  'X0 must have N rows and T columns.');
        end
        X = X0;
    end
    if numel(find(X ~= 0)) == 0
        base = ones(n, 1) / n;
        for j = 1:t
            col = base;
            col(j) = col(j) + 0.5;
            X(:, j) = col / norm(col, 1);
        end
    end
    % ---------------------------------------------------------------- exact path
    if n <= 4 || t >= n
        if isfun
            Y = A('notransp', eye(n));
        else
            Y = A;
        end
        cs = sum(abs(Y), 1);
        best = -1;
        jmax = 1;
        for j = 1:n
            if cs(j) > best
                best = cs(j);
                jmax = j;
            end
        end
        V = zeros(n, 1);
        V(jmax) = 1;
        if isfun
            W = A('notransp', V);
        else
            W = A * V;
        end
        C = norm(W, 1);
        IT = [0; 1];
        return
    end
    % ---------------------------------------------------------------- block iteration
    est = 0;
    it = 0;
    np = 1;
    while it < 250
        it = it + 1;
        if isfun
            Y = A('notransp', X);
        else
            Y = A * X;
        end
        np = np + 1;
        est_old = est;
        est = norm(Y, 1);
        if it > 1 && est <= est_old
            break
        end
        S = sign(Y);
        zrow = find(S == 0);
        if numel(zrow) > 0
            S(zrow) = 1;
        end
        if isfun
            Z = A('transp', S);
        else
            Z = A' * S;
        end
        np = np + 1;
        bestz = -1;
        jb = 1;
        for j = 1:t
            zj = norm(Z(:, j), 1);
            if zj > bestz
                bestz = zj;
                jb = j;
            end
        end
        if bestz <= est
            break
        end
        h = Z(:, jb);
        [hm, im] = max(abs(h));
        X(:, jb) = zeros(n, 1);
        X(im, jb) = 1;
    end
    if isfun
        Y = A('notransp', X);
    else
        Y = A * X;
    end
    np = np + 1;
    best = -1;
    jbest = 1;
    for j = 1:t
        cy = norm(Y(:, j), 1);
        if cy > best
            best = cy;
            jbest = j;
        end
    end
    V = X(:, jbest);
    W = Y(:, jbest);
    C = best;
    IT = [it; np];
end
