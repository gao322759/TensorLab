function p = amd(A)
%AMD Approximate minimum degree permutation.
%   P = AMD(A) returns a permutation vector P such that A(P,P) has a low
%   fill-in profile for Cholesky factorisation.  A must be square; only the
%   sparsity pattern of A+A' is used, so A need not be symmetric.
%
%   Algorithm (clean-room): minimum-degree elimination on the pattern of
%   A+A' - W. F. Tinney and J. W. Walker, "Direct solutions of sparse
%   network equations by optimally ordered triangular factorization",
%   Proc. IEEE 55(11), 1967; the exact-degree variant follows G. A. George
%   and J. W. H. Liu, "Computer Solution of Large Sparse Positive Definite
%   Systems", Prentice-Hall 1981, section 6.2.  Degrees are recomputed
%   exactly after every pivot and ties are resolved by the lowest index, so
%   P is one valid minimum-degree ordering (MATLAB's AMD uses a quotient
%   graph approximation with a different tie-breaking; both orderings are
%   valid and can differ on graphs with ties).  No MathWorks sources were
%   consulted.
%
%   See also COLAMD, SYMRCM, SYMAMD.

arguments
    A
end

[m, n] = size(A);
if m ~= n
    error('MATLAB:square', 'Matrix must be square.');
end
if n == 0
    p = zeros(0, 1);
    return;
end
if n == 1
    p = 1;
    return;
end

[ii, jj] = find(A);
G = zeros(n, n);
for t = 1:numel(ii)
    G(ii(t), jj(t)) = 1;
    G(jj(t), ii(t)) = 1;
end
for i = 1:n
    G(i, i) = 0;
end

p = zeros(n, 1);
alive = ones(1, n);
for k = 1:n
    d = sum(G, 1);
    dead = find(alive == 0);
    if numel(dead) > 0
        d(dead) = n + 1;
    end
    [bd, best] = min(d);
    if bd > n
        % cannot happen: every remaining node has degree <= n
        best = find(alive == 1, 1);
    end
    p(k) = best;
    alive(best) = 0;
    nb = find(G(best, :));
    if numel(nb) > 1
        G(nb, nb) = 1;
        for ii = 1:numel(nb)
            G(nb(ii), nb(ii)) = 0;
        end
    end
    G(best, :) = 0;
    G(:, best) = 0;
end
p = p';

end
