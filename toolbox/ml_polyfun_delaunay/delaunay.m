function t = delaunay(x, y)
%DELAUNAY Delaunay triangulation of 2-D point set.
%   T = DELAUNAY(X,Y) returns an M-by-3 matrix of triangle vertex indices.
%   Triangles are returned counterclockwise, rotated so that the smallest
%   vertex index comes first, and sorted by rows (a canonical form; MATLAB
%   leaves the order unspecified).
%
%   Clean-room implementation: Bowyer-Watson incremental algorithm
%   (Computational Geometry in C, O'Rourke, ch. 5) with an exact incircle
%   determinant.  Documented gap: three-dimensional triangulation is not
%   supported.

    n = numel(x);
    if n < 3
        error('MATLAB:delaunay:NotEnoughPts', 'At least three points are required.');
    end

    xmin = x(1);
    xmax = x(1);
    ymin = y(1);
    ymax = y(1);
    for i = 2:n
        if x(i) < xmin
            xmin = x(i);
        end
        if x(i) > xmax
            xmax = x(i);
        end
        if y(i) < ymin
            ymin = y(i);
        end
        if y(i) > ymax
            ymax = y(i);
        end
    end
    cx = (xmin + xmax) / 2;
    cy = (ymin + ymax) / 2;
    dd = xmax - xmin;
    if ymax - ymin > dd
        dd = ymax - ymin;
    end
    if dd == 0
        dd = 1;
    end
    M = 20 * dd;

    np = n + 3;
    px = zeros(np, 1);
    py = zeros(np, 1);
    for i = 1:n
        px(i) = x(i);
        py(i) = y(i);
    end
    px(n + 1) = cx - M;
    py(n + 1) = cy - M;
    px(n + 2) = cx;
    py(n + 2) = cy + M;
    px(n + 3) = cx + M;
    py(n + 3) = cy - M;

    cap = 4 * n + 20;
    T = zeros(cap, 3);
    nt = 0;
    nt = nt + 1;
    T(1, 1) = n + 1;
    T(1, 2) = n + 2;
    T(1, 3) = n + 3;
    cr0 = (px(n + 2) - px(n + 1)) * (py(n + 3) - py(n + 1)) - (py(n + 2) - py(n + 1)) * (px(n + 3) - px(n + 1));
    if cr0 < 0
        T(1, 2) = n + 3;
        T(1, 3) = n + 2;
    end

    for p = 1:n
        bad = zeros(cap, 1);
        nb = 0;
        for i = 1:nt
            a = T(i, 1);
            b = T(i, 2);
            c = T(i, 3);
            adx = px(a) - px(p);
            ady = py(a) - py(p);
            bdx = px(b) - px(p);
            bdy = py(b) - py(p);
            cdx = px(c) - px(p);
            cdy = py(c) - py(p);
            det = (adx * adx + ady * ady) * (bdx * cdy - bdy * cdx) - (bdx * bdx + bdy * bdy) * (adx * cdy - ady * cdx) + (cdx * cdx + cdy * cdy) * (adx * bdy - ady * bdx);
            if det > 0
                nb = nb + 1;
                bad(nb) = i;
            end
        end
        if nb > 0
            % boundary edges of the bad region
            e = zeros(3 * nb, 2);
            ne = 0;
            for j = 1:nb
                i = bad(j);
                ne = ne + 1;
                e(ne, 1) = T(i, 1);
                e(ne, 2) = T(i, 2);
                ne = ne + 1;
                e(ne, 1) = T(i, 2);
                e(ne, 2) = T(i, 3);
                ne = ne + 1;
                e(ne, 1) = T(i, 3);
                e(ne, 2) = T(i, 1);
            end
            bedges = zeros(3 * nb, 2);
            nbe = 0;
            for j = 1:ne
                u = e(j, 1);
                v = e(j, 2);
                found = false;
                for k2 = 1:ne
                    if e(k2, 1) == v && e(k2, 2) == u
                        found = true;
                    end
                end
                if ~found
                    nbe = nbe + 1;
                    bedges(nbe, 1) = u;
                    bedges(nbe, 2) = v;
                end
            end
            % remove bad triangles
            keepT = zeros(cap, 3);
            nk = 0;
            for i = 1:nt
                isBad = false;
                for j = 1:nb
                    if bad(j) == i
                        isBad = true;
                    end
                end
                if ~isBad
                    nk = nk + 1;
                    keepT(nk, 1) = T(i, 1);
                    keepT(nk, 2) = T(i, 2);
                    keepT(nk, 3) = T(i, 3);
                end
            end
            % add new triangles (p, u, v) in counterclockwise order
            for j = 1:nbe
                u = bedges(j, 1);
                v = bedges(j, 2);
                cr = (px(u) - px(p)) * (py(v) - py(p)) - (py(u) - py(p)) * (px(v) - px(p));
                if cr < 0
                    tmp = u;
                    u = v;
                    v = tmp;
                end
                nk = nk + 1;
                keepT(nk, 1) = p;
                keepT(nk, 2) = u;
                keepT(nk, 3) = v;
            end
            nt = nk;
            for i = 1:nt
                T(i, 1) = keepT(i, 1);
                T(i, 2) = keepT(i, 2);
                T(i, 3) = keepT(i, 3);
            end
        end
    end

    % collect triangles without super vertices, canonicalise
    keep = zeros(nt, 3);
    nkeep = 0;
    for i = 1:nt
        a = T(i, 1);
        b = T(i, 2);
        c = T(i, 3);
        if a <= n && b <= n && c <= n
            nkeep = nkeep + 1;
            keep(nkeep, 1) = a;
            keep(nkeep, 2) = b;
            keep(nkeep, 3) = c;
        end
    end
    out = zeros(nkeep, 3);
    for i = 1:nkeep
        a = keep(i, 1);
        b = keep(i, 2);
        c = keep(i, 3);
        if b < a && b < c
            out(i, 1) = b;
            out(i, 2) = c;
            out(i, 3) = a;
        elseif c < a && c < b
            out(i, 1) = c;
            out(i, 2) = a;
            out(i, 3) = b;
        else
            out(i, 1) = a;
            out(i, 2) = b;
            out(i, 3) = c;
        end
    end
    t = sortrows(out);
end
