function p = dissect(A)
%DISSECT Nested dissection ordering.
%   P = DISSECT(A) returns a permutation vector for square A obtained by
%   nested dissection of the graph of A+A'.  P is a permutation, so
%   A(P,P) is the reordered matrix.
%
%   Algorithm (clean-room): classical nested dissection - A. George, "Nested
%   dissection of a regular finite element mesh", SIAM J. Numer. Anal.
%   10(2), 1973, and A. George and J. W. H. Liu, "Computer Solution of Large
%   Sparse Positive Definite Systems", Prentice-Hall 1981, section 8.2:
%   the graph is split by a vertex separator found from a breadth-first
%   level structure, the two halves are ordered recursively and the
%   separator is numbered last.  Subgraphs of at most eight vertices are
%   ordered naturally (the separator search has no meaning there).
%   MATLAB's DISSECT uses a multilevel partitioner, so for larger graphs the
%   orderings can differ; both are valid nested-dissection orderings.
%   No MathWorks sources were consulted.
%
%   See also AMD, COLAMD, SYMAMD.

arguments
    A
end

[m, n] = size(A);
if m ~= n
    error('MATLAB:dissect:needMatrix', 'Input matrix must be square.');
end
if n == 0
    p = zeros(1, 0);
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

tmp = nd_order(G, (1:n)');
p = tmp';
end

function idx = nd_order(G, idx)
%ND_ORDER Recursive nested dissection of the subgraph induced by IDX.
n = size(G, 1);
k = numel(idx);
if k <= 8
    if k == 1
        return;
    end
    idx = idx(:);
    return;
end

% Breadth-first level structure from the first vertex of the subgraph.
insub = zeros(1, n);
insub(idx) = 1;
lvl = zeros(1, n);
seen = zeros(1, n);
queue = zeros(1, k);
queue(1) = idx(1);
seen(idx(1)) = 1;
head = 1;
tail = 1;
while head <= tail
    u = queue(head);
    head = head + 1;
    nbr = find(G(u, :));
    for t = 1:numel(nbr)
        v = nbr(t);
        if seen(v) == 0 && insub(v) == 1
            seen(v) = 1;
            lvl(v) = lvl(u) + 1;
            tail = tail + 1;
            queue(tail) = v;
        end
    end
end
reached = queue(1:tail);

if numel(reached) < k
    % Disconnected subgraph: order the reached component, then the rest.
    rest = zeros(0, 1);
    for t = 1:k
        if seen(idx(t)) == 0
            rest = [rest; idx(t)];
        end
    end
    idx = [nd_order(G, reached(:)); nd_order(G, rest)];
    return;
end

ml = max(lvl(reached));
if ml <= 1
    % No useful level structure: bisect the vertex list.
    h = floor(k / 2);
    idx = [nd_order(G, idx(1:h)); nd_order(G, idx((h+1):k))];
    return;
end

mid = floor(ml / 2);
lev = lvl(reached);
left = reached(find(lev < mid));
right = reached(find(lev > mid));
sep = reached(find(lev == mid));
if numel(sep) == 0 || numel(left) == 0 || numel(right) == 0
    h = floor(k / 2);
    idx = [nd_order(G, idx(1:h)); nd_order(G, idx((h+1):k))];
    return;
end
idx = [nd_order(G, left(:)); nd_order(G, right(:)); sep(:)];
end
