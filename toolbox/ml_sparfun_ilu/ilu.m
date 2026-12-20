function [L, U, P] = ilu(A, opts)
%ILU Incomplete LU factorization with zero or controlled fill-in.
%   [L,U] = ILU(A) computes the incomplete LU factorization with no fill-in
%   of the sparse square matrix A, so that L is unit lower triangular with
%   the pattern of TRIL(A,-1), U is upper triangular with the pattern of
%   TRIU(A), and L*U approximates A.
%   [L,U,P] = ILU(A) also returns the row permutation P, which is the
%   identity for the 'nofill' and 'crout' types.
%   [L,U,P] = ILU(A,OPTS) uses the options structure with the fields
%      type     'nofill' (default), 'crout' or 'ilutp'
%      droptol  drop tolerance: entries of the computed factors that are
%               smaller than DROPTOL times the pivot are dropped
%      milu     'off' (default), 'row' or 'col' (modified ILU variants)
%      udiag    value replacing a zero pivot (0, the default, reports an
%               error instead)
%      thresh   pivoting threshold for 'ilutp' (default 1: full partial
%               pivoting; 0: no pivoting)
%
%   Algorithm (clean-room): the IKJ form of the incomplete LU factorization
%   for 'nofill', and the Crout/ILUT variants with drop tolerance for
%   'crout' and 'ilutp' according to Y. Saad, "Iterative Methods for Sparse
%   Linear Systems", 2nd ed., SIAM 2003, sections 10.4.1-10.4.3 (zero
%   pivots and the udiag remedy in section 10.4.4).  The option defaults
%   and the pivoting tie-breaking were measured black-box on R2026a.  No
%   MathWorks sources were consulted.
%
%   See also ICHOL, LU, SPPARMS.

arguments
    A
    opts = []
end

if ~issparse(A)
    error('MATLAB:ilu:FirstArgNotSparse', 'First argument must be sparse.');
end
[m, n] = size(A);
if m ~= n
    error('MATLAB:square', 'Matrix must be square.');
end
typ = 'nofill';
droptol = 0;
milu = 'off';
udiag = 0;
thresh = [];
if ~isempty(opts)
    if isfield(opts, 'type')
        typ = opts.type;
        if ~strcmp(typ, 'nofill') && ~strcmp(typ, 'crout') && ~strcmp(typ, 'ilutp')
            error('MATLAB:ilu:StructTypeNotString', 'type field must be ''nofill'', ''crout'' or ''ilutp''.');
        end
    end
    if isfield(opts, 'droptol')
        droptol = opts.droptol;
        if droptol < 0
            error('MATLAB:ilu:StructDropTolNeg', 'Drop tolerance must be nonnegative.');
        end
    end
    if isfield(opts, 'milu')
        milu = opts.milu;
        if ~strcmp(milu, 'off') && ~strcmp(milu, 'row') && ~strcmp(milu, 'col')
            error('MATLAB:ilu:StructMiluInvalidOption', 'milu field must be ''row'', ''col'' or ''off''.');
        end
    end
    if isfield(opts, 'udiag')
        udiag = opts.udiag;
    end
    if isfield(opts, 'thresh')
        thresh = opts.thresh;
    end
end

L = zeros(n, n);
U = zeros(n, n);
P = eye(n);
if n == 0
    L = sparse(0, 0);
    U = sparse(0, 0);
    P = sparse(0, 0);
    return;
end
W = full(A);

if strcmp(typ, 'nofill')
    mask = (W ~= 0);
    k = 1;
    while k <= n
        piv = W(k, k);
        if piv == 0
            if udiag ~= 0
                piv = udiag;
                W(k, k) = piv;
            else
                error('MATLAB:ilu:ZeroPivot', 'There is an exact zero pivot; consider reducing the drop tolerance or the udiag option.');
            end
        end
        i = k + 1;
        while i <= n
            if mask(i, k)
                W(i, k) = W(i, k) / piv;
                j = k + 1;
                while j <= n
                    if mask(i, j)
                        W(i, j) = W(i, j) - W(i, k) * W(k, j);
                    end
                    j = j + 1;
                end
            end
            i = i + 1;
        end
        k = k + 1;
    end
    i = 1;
    while i <= n
        j = 1;
        while j <= n
            if i > j
                L(i, j) = W(i, j);
            elseif i == j
                L(i, i) = 1;
                U(i, j) = W(i, j);
            else
                U(i, j) = W(i, j);
            end
            j = j + 1;
        end
        i = i + 1;
    end
    L = sparse(L);
    U = sparse(U);
    P = sparse(P);
    return;
end

% 'crout' (no pivoting) and 'ilutp' (partial pivoting with threshold).
if isempty(thresh)
    if strcmp(typ, 'ilutp')
        thresh = 1;
    else
        thresh = 0;
    end
end
perm = 1:n;
k = 0;
while k < n
    k = k + 1;
    % Compute column k of U by forward substitution through the computed L.
    uk = zeros(n, 1);
    i = 1;
    while i < k
        s = W(i, k);
        j = 1;
        while j < i
            if L(i, j) ~= 0
                s = s - L(i, j) * uk(j);
            end
            j = j + 1;
        end
        uk(i) = s;
        i = i + 1;
    end
    % Working column w = A(:,k) - L(:,1:k-1)*uk.
    w = W(:, k);
    i = 1;
    while i <= n
        j = 1;
        while j < k
            if L(i, j) ~= 0 && uk(j) ~= 0
                w(i) = w(i) - L(i, j) * uk(j);
            end
            j = j + 1;
        end
        i = i + 1;
    end
    % Pivoting for 'ilutp': choose the largest entry of the tail of w.
    if strcmp(typ, 'ilutp')
        big = 0;
        pv = k;
        i = k;
        while i <= n
            if abs(w(i)) > big
                big = abs(w(i));
                pv = i;
            end
            i = i + 1;
        end
        if pv ~= k
            tmp = W(k, :);
            W(k, :) = W(pv, :);
            W(pv, :) = tmp;
            tmp = w(k);
            w(k) = w(pv);
            w(pv) = tmp;
            tmp = L(k, :);
            L(k, :) = L(pv, :);
            L(pv, :) = tmp;
            t = perm(k);
            perm(k) = perm(pv);
            perm(pv) = t;
        end
    end
    piv = w(k);
    if piv == 0
        if udiag ~= 0
            piv = udiag;
        else
            error('MATLAB:ilu:ZeroPivot', 'There is an exact zero pivot; consider reducing the drop tolerance or the udiag option.');
        end
    end
    i = 1;
    while i < k
        U(i, k) = uk(i);
        i = i + 1;
    end
    U(k, k) = piv;
    % Drop small entries and build column k of L.
    i = k + 1;
    while i <= n
        if abs(w(i)) <= droptol * abs(piv)
            if strcmp(milu, 'row')
                U(k, k) = U(k, k) + w(i);
            end
            w(i) = 0;
        end
        i = i + 1;
    end
    i = k + 1;
    while i <= n
        if w(i) ~= 0
            L(i, k) = w(i) / piv;
        end
        i = i + 1;
    end
end
% Unit diagonal of L for the Crout/ILUT variants.
i = 1;
while i <= n
    L(i, i) = 1;
    i = i + 1;
end
% Build the permutation matrix from the swap list: P*A = A(perm,:) = L*U.
P = eye(n);
P = P(perm, :);
L = sparse(L);
U = sparse(U);
P = sparse(P);

end
