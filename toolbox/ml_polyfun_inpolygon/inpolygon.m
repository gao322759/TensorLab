function [in, on] = inpolygon(x, y, xv, yv)
%INPOLYGON Points located inside or on edge of polygonal region.
%   [IN,ON] = INPOLYGON(X,Y,XV,YV) returns logical arrays indicating whether
%   the query points (X,Y) are inside (IN) or exactly on the edge (ON) of
%   the polygon defined by vertices (XV,YV).  Points on the edge also count
%   as inside.  Vector query inputs return column vectors; matrix inputs
%   preserve their shape (MATLAB R2026a behaviour).
%
%   Clean-room implementation: even-odd ray casting for the interior test
%   plus an exact cross-product/box test for the edges.

    n = numel(x);
    nv = numel(xv);
    if nv < 3
        error('MATLAB:inpolygon:NotEnoughVertices', 'Polygon must have at least three vertices.');
    end

    px = 0;
    py = 0;

    if n == 1
        px = x;
        py = y;
        onEdge = false;
        inside = false;
        for e = 1:nv
            e2 = e + 1;
            if e2 > nv
                e2 = 1;
            end
            ax = xv(e);
            ay = yv(e);
            bx = xv(e2);
            by = yv(e2);
            cr = (bx - ax) * (py - ay) - (by - ay) * (px - ax);
            if cr == 0
                xlo = ax;
                xhi = bx;
                if xlo > xhi
                    tmp = xlo;
                    xlo = xhi;
                    xhi = tmp;
                end
                ylo = ay;
                yhi = by;
                if ylo > yhi
                    tmp = ylo;
                    ylo = yhi;
                    yhi = tmp;
                end
                if px >= xlo && px <= xhi && py >= ylo && py <= yhi
                    onEdge = true;
                end
            end
            if (ay > py) ~= (by > py)
                xint = ax + (py - ay) * (bx - ax) / (by - ay);
                if px < xint
                    inside = ~inside;
                end
            end
        end
        in = 0;
        on = 0;
        if onEdge
            in = 1;
            on = 1;
        elseif inside
            in = 1;
        end
        return;
    end

    d = size(x);
    isMatrix = false;
    if numel(d) == 2
        if d(1) > 1 && d(2) > 1
            isMatrix = true;
        end
    end
    if isMatrix
        in = zeros(d(1), d(2));
        on = zeros(d(1), d(2));
    else
        in = zeros(n, 1);
        on = zeros(n, 1);
    end

    for k = 1:n
        px = x(k);
        py = y(k);

        onEdge = false;
        inside = false;
        for e = 1:nv
            e2 = e + 1;
            if e2 > nv
                e2 = 1;
            end
            ax = xv(e);
            ay = yv(e);
            bx = xv(e2);
            by = yv(e2);

            cr = (bx - ax) * (py - ay) - (by - ay) * (px - ax);
            if cr == 0
                xlo = ax;
                xhi = bx;
                if xlo > xhi
                    tmp = xlo;
                    xlo = xhi;
                    xhi = tmp;
                end
                ylo = ay;
                yhi = by;
                if ylo > yhi
                    tmp = ylo;
                    ylo = yhi;
                    yhi = tmp;
                end
                if px >= xlo && px <= xhi && py >= ylo && py <= yhi
                    onEdge = true;
                end
            end

            if (ay > py) ~= (by > py)
                xint = ax + (py - ay) * (bx - ax) / (by - ay);
                if px < xint
                    inside = ~inside;
                end
            end
        end

        if isMatrix
            r = mod(k - 1, d(1)) + 1;
            c = floor((k - 1) / d(1)) + 1;
            if onEdge
                in(r, c) = 1;
                on(r, c) = 1;
            elseif inside
                in(r, c) = 1;
            end
        elseif onEdge
            in(k) = 1;
            on(k) = 1;
        elseif inside
            in(k) = 1;
        end
    end
end
