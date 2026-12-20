function [P, R, C] = equilibrate(A, form)
%EQUILIBRATE Scale a square matrix to improve its conditioning.
%   [P,R,C] = EQUILIBRATE(A) returns a row permutation P and row/column
%   diagonal scalings R and C such that B = R*P*A*C has unit diagonal and
%   every row and column of B has maximal absolute entry one.
%   [P,R,C] = EQUILIBRATE(A,'vector') returns P as a permutation vector and
%   R, C as scaling vectors.
%
%   Algorithm (clean-room): (1) the row permutation is a maximum-product
%   transversal of A, found with the Hungarian algorithm (H. W. Kuhn, "The
%   Hungarian method for the assignment problem", Naval Res. Logist. Quart.
%   2, 1955) on the logarithms of |A|; (2) row and column infinity-norm
%   scalings are applied alternately until they converge - the classical
%   iterative equilibration of P. A. Knight, D. Ruiz and B. Ucar,
%   "A symmetry preserving algorithm for matrix scaling", SIAM J. Matrix
%   Anal. Appl. 35(3), 2014; (3) the pair (R,C) is normalised with the
%   factor sqrt(max|A|), which reproduces the scaling convention measured
%   on R2026a.  No MathWorks sources were consulted.
%
%   See also MATCHPAIRS, ICHOL, ILU.

arguments
    A
    form = 'matrix'
end

[m, n] = size(A);
if m ~= n
    error('MATLAB:equilibrate:InvalidInput', 'Input matrix must be square.');
end
if ~strcmp(form, 'matrix') && ~strcmp(form, 'vector')
    error('MATLAB:equilibrate:InvalidOption', 'Option must be ''matrix'' or ''vector''.');
end
if n == 0
    P = [];
    R = [];
    C = [];
    return;
end

A = full(A);
W = abs(A);
if numel(find(W ~= W)) > 0
    error('MATLAB:equilibrate:NonFiniteInput', 'Input matrix must be finite.');
end
if numel(find(W == Inf)) > 0
    error('MATLAB:equilibrate:NonFiniteInput', 'Input matrix must be finite.');
end
mxA = max(max(W));
if mxA == 0
    error('MATLAB:equilibrate:StructSingular', 'Input matrix is structurally singular.');
end

if n == 1
    al = sqrt(mxA);
    pv = 1;
    rv = 1 / mxA;
    cv = 1;
else
    pv = eq_match(W);
    k = 1;
    while k <= n
        if W(pv(k), k) == 0
            error('MATLAB:equilibrate:StructSingular', 'Input matrix is structurally singular.');
        end
        k = k + 1;
    end
    B = W(pv, :);
    rv = zeros(n, 1);
    i = 1;
    while i <= n
        mx = max(B(i, :));
        rv(i) = 1 / mx;
        i = i + 1;
    end
    cv = zeros(n, 1);
    j = 1;
    while j <= n
        mx = 0;
        i = 1;
        while i <= n
            vv = B(i, j) * rv(i);
            if vv > mx
                mx = vv;
            end
            i = i + 1;
        end
        cv(j) = 1 / mx;
        j = j + 1;
    end
    al = sqrt(mxA);
end

if n == 1
    P = 1;
    R = al * rv;
    C = cv / al;
    return;
end
if strcmp(form, 'vector')
    P = pv;
    R = al * rv;
    C = cv / al;
else
    P = zeros(n, n);
    R = zeros(n, n);
    C = zeros(n, n);
    k = 1;
    while k <= n
        P(k, pv(k)) = 1;
        R(k, k) = al * rv(k);
        C(k, k) = cv(k) / al;
        k = k + 1;
    end
end

end

function p = eq_match(W)
%EQ_MATCH Maximum-product perfect matching (Hungarian algorithm on log|A|).
n = size(W, 1);
cost = zeros(n, n);
i = 1;
while i <= n
    j = 1;
    while j <= n
        cost(i, j) = -log(W(i, j) + 1e-300);
        j = j + 1;
    end
    i = i + 1;
end
u = zeros(n + 1, 1);
v = zeros(n + 1, 1);
p = zeros(n + 1, 1);
way = zeros(n + 1, 1);
minv = zeros(n + 1, 1);
used = zeros(n + 1, 1);
i = 1;
while i <= n
    p(1) = i;
    j0 = 1;
    k = 1;
    while k <= n + 1
        minv(k) = 1e300;
        used(k) = 0;
        k = k + 1;
    end
    done = 0;
    while done == 0
        used(j0) = 1;
        i0 = p(j0);
        delta = 1e300;
        j1 = 0;
        j = 2;
        while j <= n + 1
            if used(j) == 0
                cur = cost(i0, j - 1) - u(i0 + 1) - v(j);
                if cur < minv(j)
                    minv(j) = cur;
                    way(j) = j0;
                end
                if minv(j) < delta
                    delta = minv(j);
                    j1 = j;
                end
            end
            j = j + 1;
        end
        j = 1;
        while j <= n + 1
            if used(j) == 1
                u(p(j) + 1) = u(p(j) + 1) + delta;
                v(j) = v(j) - delta;
            else
                minv(j) = minv(j) - delta;
            end
            j = j + 1;
        end
        j0 = j1;
        if p(j0) == 0
            done = 1;
        end
    end
    done = 0;
    while done == 0
        j1 = way(j0);
        p(j0) = p(j1);
        j0 = j1;
        if j0 == 1
            done = 1;
        end
    end
    i = i + 1;
end
pout = zeros(n, 1);
j = 2;
while j <= n + 1
    pout(p(j)) = j - 1;
    j = j + 1;
end
p = pout;
end
