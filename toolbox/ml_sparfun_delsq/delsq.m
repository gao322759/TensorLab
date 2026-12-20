function D = delsq(G)
%DELSQ Five-point discrete negative Laplacian on a grid.
%   D = DELSQ(G) takes a dense grid matrix G (as produced by NUMGRID or
%   NESTED) whose positive entries number the grid nodes 1..m, and returns
%   the m-by-m sparse matrix of the two-dimensional five-point discrete
%   negative Laplacian: 4 on the diagonal, -1 between grid neighbours.
%
%   Algorithm (clean-room): the classical five-point finite-difference
%   stencil for -Laplacian on a tensor grid (R. J. LeVeque, "Finite
%   Difference Methods for Ordinary and Partial Differential Equations",
%   SIAM 2007, section 2.4).  Grid neighbours are the 4-connected cells of
%   G that also carry a positive node number.  No MathWorks sources were
%   consulted.
%
%   See also NUMGRID, DEL2.

arguments
    G
end

if isempty(G)
    D = sparse(0, 0);
    return;
end

[nr, nc] = size(G);
N = zeros(nr, nc);
pos = find(G > 0);
m = numel(pos);
if m == 0
    D = sparse(0, 0);
    return;
end
N(pos) = G(pos);

% The positive entries must be exactly the numbers 1..m (this is what
% NUMGRID and NESTED produce); anything else is an invalid grid.
if max(max(N)) ~= m
    error('MATLAB:badsubscript', 'Subscript indices must either be real positive integers or logicals.');
end
vals = sort(N(pos));
if m > 1
    steps = vals(2:m) - vals(1:m-1);
    if numel(find(steps ~= 1)) > 0
        error('MATLAB:badsubscript', 'Subscript indices must either be real positive integers or logicals.');
    end
end

% Horizontal and vertical neighbour pairs, both directions.
I = zeros(0, 1);
J = zeros(0, 1);
if nc > 1
    H1 = N(:, 1:nc-1);
    H2 = N(:, 2:nc);
    hk = find((H1 > 0) & (H2 > 0));
    if numel(hk) > 0
        a = H1(hk);
        b = H2(hk);
        I = [I; a; b];
        J = [J; b; a];
    end
end
if nr > 1
    V1 = N(1:nr-1, :);
    V2 = N(2:nr, :);
    vk = find((V1 > 0) & (V2 > 0));
    if numel(vk) > 0
        a = V1(vk);
        b = V2(vk);
        I = [I; a; b];
        J = [J; b; a];
    end
end

I = [I; (1:m)'];
J = [J; (1:m)'];
nedge = numel(I) - m;
V = zeros(numel(I), 1);
if nedge > 0
    V(1:nedge) = -1;
end
V((nedge+1):numel(V)) = 4;
D = sparse(I, J, V, m, m);

end
