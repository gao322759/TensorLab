function [X, resnorm] = sqrtm(A)
%SQRTM Principal square root of a matrix.
%   X = SQRTM(A) returns the principal square root of the square matrix A:
%   the unique square root whose eigenvalues have nonnegative real part, so
%   that X*X = A up to rounding.
%   [X,RESNORM] = SQRTM(A) also returns the relative residual
%   norm(A-X*X,1)/norm(A,1).  (MATLAB's third output ALPHA is not provided by
%   this build because a toolbox function here cannot read NARGOUT.)
%
%   Method (Schur method): A = U*T*U' with T upper triangular (SCHUR), and the
%   square root of the triangular factor is computed blockwise.
%   1. Consecutive equal diagonal entries of T are grouped into blocks; the
%      diagonal block of sqrt(T) follows from the binomial series
%         sqrt(lambda*I + E) = sqrt(lambda)*(I + c1*E/lambda + c2*(E/lambda)^2 + ...)
%      with c_k = (1/2)(-1/2)...(1/2-k+1)/k!.  Because E is strictly upper
%      triangular and nilpotent of index p, the series terminates exactly for
%      a p-by-p block, so confluent eigenvalues (Jordan blocks) are handled.
%   2. The remaining entries of sqrt(T) satisfy the Parlett recurrence
%      obtained from sqrt(T)*sqrt(T) = T and T*sqrt(T) = sqrt(T)*T:
%         S(i,j) = [T(i,j)*(S(i,i)-S(j,j)) + sum_{i<k<j}(S(i,k)T(k,j)-T(i,k)S(k,j))]
%                  / (T(i,i)-T(j,j)),
%      and the denominator is nonzero because those entries separate distinct
%      blocks.
%   3. X = U*S*U' and, for a real A with a real square root, X is real.
%
%   Reference: N. J. Higham, "Functions of Matrices: Theory and Computation",
%   SIAM, 2008, ch. 6 (the Schur method for the square root) and ch. 4;
%   P. I. Davies and N. J. Higham, "A Schur-Parlett algorithm for computing
%   matrix functions", SIAM J. Matrix Anal. Appl. 25 (2003) 464-485;
%   G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed., sec. 7.6.
%
%   Difference from MATLAB: an eigenvalue at zero raises SQRTM:SINGULARMATRIX
%   instead of returning a matrix with Inf entries (MATLAB warns and returns
%   the singular square root when it exists).

    arguments
        A
    end
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:sqrtm:inputMustBeSquare', 'Input matrix must be square.');
    end
    X = zeros(0, 0);
    resnorm = 0;
    if n == 0
        return
    end
    epsm = 2.2204460492503131e-16;
    if n == 1
        X = sqrt(A(1, 1) + 0i);
        if isreal(A) && imag(X) == 0
            X = real(X);
        end
        d = abs(A(1, 1));
        if d > 0
            resnorm = abs(A(1, 1) - X * X) / d;
        end
        return
    end
    % ---- complex Schur form.
    [U, T] = schur(A, 'complex');
    % ---- group confluent diagonal entries into blocks.
    blk = zeros(n, 1);
    bid = 1;
    blk(1) = 1;
    for i = 2:n
        if abs(T(i, i) - T(i - 1, i - 1)) <= 1e-12 * (abs(T(i, i)) + abs(T(i - 1, i - 1)) + 1e-300)
            blk(i) = bid;
        else
            bid = bid + 1;
            blk(i) = bid;
        end
    end
    % ---- diagonal blocks by the terminating binomial series.
    S = zeros(n, n) + 0i;
    i = 1;
    while i <= n
        j = i;
        while j < n && blk(j + 1) == blk(i)
            j = j + 1;
        end
        lam = T(i, i);
        if abs(lam) == 0
            error('sqrtm:singularMatrix', ...
                  'Matrix is singular to working precision; the principal square root does not exist.');
        end
        p = j - i + 1;
        sl = sqrt(lam);
        if p == 1
            S(i, i) = sl;
        else
            E = zeros(p, p) + 0i;
            for r = 1:p
                for c = 1:p
                    if r ~= c
                        E(r, c) = T(i + r - 1, i + c - 1);
                    end
                end
            end
            E = E / lam;
            Pw = eye(p) + 0i;
            acc = eye(p) + 0i;
            coef = 1;
            for kk = 1:p - 1
                coef = coef * (0.5 - (kk - 1)) / kk;
                Pw = Pw * E;
                acc = acc + coef * Pw;
            end
            for r = 1:p
                for c = 1:p
                    S(i + r - 1, i + c - 1) = sl * acc(r, c);
                end
            end
        end
        i = j + 1;
    end
    % ---- Parlett recurrence for the entries between distinct blocks.
    for d = 1:n - 1
        for i = 1:n - d
            j = i + d;
            if blk(i) ~= blk(j)
                num = T(i, j) * (S(i, i) - S(j, j));
                if j > i + 1
                    for kk = i + 1:j - 1
                        num = num + S(i, kk) * T(kk, j) - T(i, kk) * S(kk, j);
                    end
                end
                S(i, j) = num / (T(i, i) - T(j, j));
            end
        end
    end
    X = U * S * U';
    if isreal(A)
        if norm(imag(X), 'fro') <= 1e-13 * (norm(X, 'fro') + 1e-300)
            X = real(X);
        end
    end
    nrm = norm(A, 1);
    r = norm(A - X * X, 1);
    if nrm > 0
        resnorm = r / nrm;
    else
        resnorm = r;
    end
    if ~isreal(resnorm) || ~isfinite(resnorm)
        resnorm = r;
    end
end
