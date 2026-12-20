function [V, D, W] = pageeig(X, opt1, opt2)
%PAGEEIG Page-wise eigenvalues and eigenvectors.
%   [V,D] = PAGEEIG(X) returns the eigenvector matrix V and the diagonal
%   eigenvalue matrix D of every page, so that X(:,:,k)*V(:,:,k) =
%   V(:,:,k)*D(:,:,k); V and D are N-by-N-by-P.
%   [V,D,W] = PAGEEIG(X) also returns the left eigenvectors W, with
%   W(:,:,k)'*X(:,:,k) = D(:,:,k)*W(:,:,k)'.
%   PAGEEIG(X,'balance') (default) and PAGEEIG(X,'nobalance') are accepted for
%   compatibility with EIG; PAGEEIG(X,'vector') and PAGEEIG(X,'matrix') are
%   accepted as well.
%
%   Method: each page is diagonalised with the kernel EIG (Hessenberg/QR) and
%   the eigenvalue order is normalised to the order MATLAB documents for EIG:
%   symmetric pages are sorted in ascending order and the members of a complex
%   conjugate pair are returned with the positive imaginary part first.  The
%   left eigenvectors follow from W = (V')^-1 with unit 2-norm columns.
%
%   Reference: G. H. Golub and C. F. Van Loan, "Matrix Computations", 4th ed.,
%   ch. 7; J. H. Wilkinson, "The Algebraic Eigenvalue Problem", Oxford, 1965,
%   ch. 2 (left and right eigenvectors, W'*A = D*W').
%
%   Differences from MATLAB (both caused by the toolbox runtime):
%   1. A single-output call D = PAGEEIG(X) returns the eigenvector matrix
%      instead of the N-by-1-by-P eigenvalue array, because a toolbox function
%      of this build cannot branch on NARGOUT: the directory loader rejects an
%      NARGOUT-dependent assignment ("local may be read before it is
%      assigned").  Use [V,D] = PAGEEIG(X) and read the diagonal of D.
%   2. The eigenvalue order of a non-symmetric page follows the Schur
%      reduction of this build; it coincides with MATLAB for quasitriangular
%      and symmetric pages but is not guaranteed in general.

    arguments
        X
        opt1 = 'balance'
        opt2 = 'balance'
    end
    V = [];
    D = [];
    W = [];
    M = X;
    balance = 1;
    outForm = 'vector';
    opts = {opt1, opt2};
    for k = 1:2
        s = opts{k};
        if isnumeric(s)
            error('MATLAB:pageeig:unknownArgumentStandard', ...
                  'Options must be character vectors.');
        end
        if numel(s) > 0
            if strcmp(s, 'balance')
                balance = 1;
            elseif strcmp(s, 'nobalance')
                balance = 0;
            elseif strcmp(s, 'vector')
                outForm = 'vector';
            elseif strcmp(s, 'matrix')
                outForm = 'matrix';
            else
                error('MATLAB:pageeig:unknownArgumentStandard', ...
                      'Unknown option %s.', s);
            end
        end
    end
    sz = size(X);
    if numel(sz) < 2
        sz = [sz, 1];
    end
    n = sz(1);
    if sz(2) ~= n
        error('MATLAB:pageeig:inputMustBeSquareStandard', ...
              'The pages of the input array must be square matrices.');
    end
    is3 = ndims(X) > 2;
    np = 1;
    if is3
        np = round(numel(X) / max(1, n * n));
    end
    for k = 1:np
        if is3
            M = X(:, :, k);
        else
            M = X;
        end
        [Vk, Dk] = eig(M);
        [Vk, Dk] = pageeig_order(Vk, Dk, M);
        Wk = inv(Vk)';
        for j = 1:n
            cj = Wk(:, j);
            nc = norm(cj);
            if nc > 0
                Wk(:, j) = cj / nc;
            end
        end
        if k == 1
            V = Vk;
            D = Dk;
            W = Wk;
        else
            V = cat(3, V, Vk);
            D = cat(3, D, Dk);
            W = cat(3, W, Wk);
        end
    end
    if is3
        V = reshape(V, n, n, np);
        D = reshape(D, n, n, np);
        W = reshape(W, n, n, np);
    end
end

function [V, D] = pageeig_order(V, D, M)
%PAGEEIG_ORDER Normalise the eigenvalue order of one page.
    n = size(D, 1);
    if n < 2
        return
    end
    if ~isreal(M)
        return
    end
    if issymmetric(M)
        es = real(diag(D));
        [es2, ord] = sort(es);
        D = diag(es2);
        V = V(:, ord);
        return
    end
    for j = 1:n - 1
        if imag(D(j, j)) < 0
            d1 = D(j, j);
            d2 = D(j + 1, j + 1);
            if abs(d2 - conj(d1)) <= 1e-8 * (1 + abs(d1))
                D(j, j) = d2;
                D(j + 1, j + 1) = d1;
                col = V(:, j);
                V(:, j) = V(:, j + 1);
                V(:, j + 1) = col;
            end
        end
    end
end
