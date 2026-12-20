function G = nested(n)
%NESTED Number the grid points of the square in nested dissection order.
%   G = NESTED(N) returns the N-by-N grid of the square -1 <= x,y <= 1 with
%   the (N-2)-by-(N-2) interior points numbered in nested dissection order:
%   the interior is bisected along its middle column, the two halves are
%   numbered recursively, and the separator column is numbered last; the
%   bisection direction alternates between columns and rows.  Zero marks
%   the boundary points.  G is the same grid that NUMGRID('N',N) returns
%   and DELSQ(NESTED(N)) is the five-point Laplacian on it.
%
%   Algorithm (clean-room): recursive nested dissection ordering of a
%   regular grid, as described in A. George and J. W. H. Liu, "Computer
%   Solution of Large Sparse Positive Definite Systems", Prentice-Hall
%   1981, chapter 4 (bisection tree, ordering of the halves before the
%   separator).  The exact tie-breaking of the split (the middle point
%   counting from the left/top for even sizes) was measured black-box
%   against R2026a.  No MathWorks sources were consulted.
%
%   See also NUMGRID, DELSQ.

arguments
    n
end

if ~isnumeric(n)
    error('MATLAB:NonIntegerInput', 'Size input must be integers.');
end
if numel(n) ~= 1 || n ~= fix(n)
    error('MATLAB:NonIntegerInput', 'Size input must be integers.');
end
if n < 0
    n = 0;
end
if n <= 2
    G = zeros(n, n);
    return;
end
G = zeros(n, n);
G = nested_fill(G, 2, n - 1, 2, n - 1, 0);

end

function [G, cnt] = nested_fill(G, r1, r2, c1, c2, cnt)
%NESTED_FILL Recursive bisection: halves first, separator last.
if r1 > r2 || c1 > c2
    return;
end
if r1 == r2 && c1 == c2
    cnt = cnt + 1;
    G(r1, c1) = cnt;
    return;
end
if c1 == c2
    i = r1;
    while i <= r2
        cnt = cnt + 1;
        G(i, c1) = cnt;
        i = i + 1;
    end
    return;
end
if r1 == r2
    j = c1;
    while j <= c2
        cnt = cnt + 1;
        G(r1, j) = cnt;
        j = j + 1;
    end
    return;
end
% Bisect the longer dimension of the block; a square block is bisected along
% its columns (this tie-breaking is what R2026a uses).
nr = r2 - r1 + 1;
nc = c2 - c1 + 1;
if nc >= nr
    mid = c1 + ceil(nc / 2) - 1;
    [G, cnt] = nested_fill(G, r1, r2, c1, mid - 1, cnt);
    [G, cnt] = nested_fill(G, r1, r2, mid + 1, c2, cnt);
    i = r1;
    while i <= r2
        cnt = cnt + 1;
        G(i, mid) = cnt;
        i = i + 1;
    end
else
    mid = r1 + ceil(nr / 2) - 1;
    [G, cnt] = nested_fill(G, r1, mid - 1, c1, c2, cnt);
    [G, cnt] = nested_fill(G, mid + 1, r2, c1, c2, cnt);
    j = c1;
    while j <= c2
        cnt = cnt + 1;
        G(mid, j) = cnt;
        j = j + 1;
    end
end
end
