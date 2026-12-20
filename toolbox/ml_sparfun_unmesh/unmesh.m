function [N, F] = unmesh(E)
%UNMESH Convert a mesh edge list to node coordinates and graph Laplacian.
%   [N,F] = UNMESH(E) takes an M-by-4 edge list with rows [X1 Y1 X2 Y2]
%   (endpoint coordinates of each edge) and returns
%   N - sparse N-by-N graph Laplacian of the mesh graph (diagonal = number
%       of distinct neighbours, -1 for each connected pair),
%   F - N-by-2 matrix of node coordinates, sorted lexicographically
%       (by X, then Y) as R2026a does.
%
%   Algorithm (clean-room): collect the endpoints, sort them
%   lexicographically, remove duplicates by exact equality, then assemble
%   the standard graph Laplacian (Biggs 1993). No MathWorks sources were
%   consulted.

    if ~(strcmp(class(E), 'double') || strcmp(class(E), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if size(E, 2) ~= 4
        error('MATLAB:unmesh:InvalidEdgeList', 'Edges must be rows of the form [x1 y1 x2 y2].');
    end

    m = size(E, 1);

    % Flat endpoint list.
    raw = zeros(2 * m + 1, 2);
    for k = 1:m
        raw(2 * k - 1, 1) = real(E(k, 1));
        raw(2 * k - 1, 2) = real(E(k, 2));
        raw(2 * k, 1) = real(E(k, 3));
        raw(2 * k, 2) = real(E(k, 4));
    end

    % Insertion sort lexicographically.
    nraw = 2 * m;
    for i = 2:nraw
        xk = raw(i, 1);
        yk = raw(i, 2);
        j = i - 1;
        while j >= 1 && (raw(j, 1) > xk || (raw(j, 1) == xk && raw(j, 2) > yk))
            raw(j + 1, 1) = raw(j, 1);
            raw(j + 1, 2) = raw(j, 2);
            j = j - 1;
        end
        raw(j + 1, 1) = xk;
        raw(j + 1, 2) = yk;
    end

    % Drop duplicates.
    pts = zeros(nraw + 1, 2);
    np = 0;
    for i = 1:nraw
        if np == 0
            np = 1;
            pts(1, 1) = raw(1, 1);
            pts(1, 2) = raw(1, 2);
        elseif raw(i, 1) ~= pts(np, 1) || raw(i, 2) ~= pts(np, 2)
            np = np + 1;
            pts(np, 1) = raw(i, 1);
            pts(np, 2) = raw(i, 2);
        end
    end

    % Laplacian on the sorted node numbering.
    L = zeros(np, np);
    for k = 1:m
        i1 = 0;
        i2 = 0;
        for q = 1:np
            if pts(q, 1) == real(E(k, 1)) && pts(q, 2) == real(E(k, 2))
                i1 = q;
            end
            if pts(q, 1) == real(E(k, 3)) && pts(q, 2) == real(E(k, 4))
                i2 = q;
            end
        end
        if i1 ~= i2
            L(i1, i2) = -1;
            L(i2, i1) = -1;
        end
    end
    for i = 1:np
        dg = 0;
        for j = 1:np
            if L(i, j) ~= 0
                dg = dg + 1;
            end
        end
        L(i, i) = dg;
    end

    N = sparse(L);
    F = zeros(np, 2);
    for i = 1:np
        F(i, 1) = pts(i, 1);
        F(i, 2) = pts(i, 2);
    end
end
