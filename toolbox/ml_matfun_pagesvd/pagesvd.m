function [U, S, V] = pagesvd(X, opt)
%PAGESVD Page-wise singular value decomposition.
%   [U,S,V] = PAGESVD(X) returns the singular value decomposition of every
%   page of X, so that X(:,:,k) = U(:,:,k)*S(:,:,k)*V(:,:,k)' with U and V
%   unitary and S diagonal.  U, S and V are m-by-m-by-p, m-by-n-by-p and
%   n-by-n-by-p.
%   [U,S,V] = PAGESVD(X,'econ') returns the economy-size pages: U is
%   m-by-k-by-p, S is k-by-k-by-p and V is n-by-k-by-p with k = min(m,n).
%   U = PAGESVD(X) returns the first output of this build, see the note below.
%
%   Method: every page is decomposed with the kernel SVD and the results are
%   stacked along the third dimension (the same page-wise convention as
%   PAGEINV and PAGEEIG).
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th
%   ed., Johns Hopkins University Press, 2013, sec. 2.5.5 and 5.5 (existence
%   and uniqueness of the SVD).
%
%   Differences from MATLAB:
%   1. A single-output call returns U instead of S, because a function of this
%      build cannot read NARGOUT.  Use [U,S,V] = PAGESVD(X).
%   2. The signs of the singular vectors are not unique, so only the
%      decomposition identities U*S*V' = X and U'*U = I are meaningful.

    arguments
        X
        opt = 'matrix'
    end
    sz = size(X);
    if numel(sz) < 2
        sz = [sz, 1];
    end
    m = sz(1);
    n = sz(2);
    econ = 0;
    if isnumeric(opt)
        error('MATLAB:pagesvd:unknownOption', 'Unknown option.');
    end
    if numel(opt) > 0
        if strcmp(opt, 'econ')
            econ = 1;
        elseif ~(strcmp(opt, 'vector') || strcmp(opt, 'matrix'))
            error('MATLAB:pagesvd:unknownOption', 'Unknown option.');
        end
    end
    if m == 0 || n == 0
        U = zeros(0, 0, 0);
        S = zeros(0, 0, 0);
        V = zeros(0, 0, 0);
        return
    end
    is3 = ndims(X) > 2;
    np = 1;
    if is3
        np = round(numel(X) / max(1, m * n));
    end
    if econ
        mu = m;
        if n < m
            mu = n;
        end
        su = mu;
        sv = mu;
    else
        mu = m;
        su = m;
        sv = n;
    end
    Ua = 0;
    Sa = 0;
    Va = 0;
    for p = 1:np
        if is3
            M = X(:, :, p);
        else
            M = X;
        end
        [Up, Sp, Vp] = svd(M);
        if econ
            Up = Up(:, 1:su);
            Sp = Sp(1:su, 1:sv);
            Vp = Vp(:, 1:sv);
        end
        if p == 1
            Ua = Up;
            Sa = Sp;
            Va = Vp;
        else
            Ua = cat(3, Ua, Up);
            Sa = cat(3, Sa, Sp);
            Va = cat(3, Va, Vp);
        end
    end
    U = reshape(Ua, m, mu, np);
    S = reshape(Sa, su, sv, np);
    V = reshape(Va, n, sv, np);
end
