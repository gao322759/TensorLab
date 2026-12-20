function [p, stats] = colamd(S, knobs)
%COLAMD Column approximate minimum degree permutation.
%   P = COLAMD(S) returns a column permutation for sparse LU factorisation
%   that keeps the fill-in low.  S need not be square.  The optional
%   KNOBS vector is accepted for signature compatibility but is not used.
%   [P,STATS] = COLAMD(S) also returns STATS, a 20-by-1 vector whose first
%   two entries are the number of empty rows and empty columns that were
%   removed before ordering (the remaining ordering statistics of the
%   COLAMD report are not reproduced by this port).
%
%   Algorithm (clean-room): exact minimum-degree ordering of the column
%   intersection graph of S (two columns adjacent when they share a row) -
%   T. A. Davis, J. R. Gilbert, S. I. Larimore and E. G. Ng, "A column
%   approximate minimum degree ordering algorithm", SIAM J. Matrix Anal.
%   Appl. 17(4), 1996, with degrees recomputed exactly and ties broken by
%   the lowest column index (MATLAB's COLAMD uses a quotient-graph
%   approximation with different tie-breaking; both orderings are valid
%   and can differ on graphs with ties).  No MathWorks sources were
%   consulted.
%
%   See also COLPERM, AMD, SYMAMD.

arguments
    S
    knobs = []
end

[m, n] = size(S);
if n == 0
    p = zeros(0, 1);
    stats = zeros(20, 1);
    return;
end
if n == 1
    p = 1;
    stats = zeros(20, 1);
    if numel(find(sum(S, 2) == 0)) > 0
        stats(1) = numel(find(sum(S, 2) == 0));
    end
    return;
end

B = zeros(m, n);
[ii, jj] = find(S);
for t = 1:numel(ii)
    B(ii(t), jj(t)) = 1;
end
rows_used = sum(B, 2);
cols_used = sum(B, 1);
stats = zeros(20, 1);
stats(1) = numel(find(rows_used == 0));
stats(2) = numel(find(cols_used == 0));

% Column intersection graph: columns i and j are adjacent when some row has
% nonzeros in both.
G = double((B' * B) ~= 0);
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
