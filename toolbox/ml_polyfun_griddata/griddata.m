function vq = griddata(x, y, z, xq, yq, method)
%GRIDDATA Interpolate scattered data.
%   VQ = GRIDDATA(X,Y,Z,XQ,YQ) interpolates the scattered data (X,Y,Z) at the
%   query points (XQ,YQ) using linear interpolation over the Delaunay
%   triangulation.  VQ = GRIDDATA(...,METHOD) selects 'linear' (default) or
%   'nearest'.  Query points outside the convex hull yield NaN for 'linear'.
%
%   Clean-room implementation (Delaunay triangulation + barycentric linear
%   interpolation).  Documented gaps: no cubic/v4 methods and no
%   duplicate-point handling beyond the triangulation itself.

    arguments
        x
        y
        z
        xq
        yq
        method = 'linear'
    end

    if ~(strcmp(method, 'linear') || strcmp(method, 'nearest'))
        error('MATLAB:griddata:invalidMethod', 'Only linear and nearest interpolation are supported.');
    end

    t = delaunay(x, y);
    nt = size(t, 1);
    nq = numel(xq);

    out = zeros(1, nq + 1);
    for q = 1:nq
        if nq == 1
            qx = xq;
            qy = yq;
        else
            qx = xq(q);
            qy = yq(q);
        end

        if strcmp(method, 'nearest')
            best = Inf;
            bidx = 1;
            for i = 1:numel(x)
                dx = x(i) - qx;
                dy = y(i) - qy;
                s = dx * dx + dy * dy;
                if s < best
                    best = s;
                    bidx = i;
                end
            end
            out(1, q) = z(bidx);
        else
            val = NaN;
            found = false;
            for i = 1:nt
                i1 = t(i, 1);
                i2 = t(i, 2);
                i3 = t(i, 3);
                x1 = x(i1);
                y1 = y(i1);
                x2 = x(i2);
                y2 = y(i2);
                x3 = x(i3);
                y3 = y(i3);
                den = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3);
                if den ~= 0
                    l1 = ((y2 - y3) * (qx - x3) + (x3 - x2) * (qy - y3)) / den;
                    l2 = ((y3 - y1) * (qx - x3) + (x1 - x3) * (qy - y3)) / den;
                    l3 = 1 - l1 - l2;
                    if l1 >= -1e-12 && l2 >= -1e-12 && l3 >= -1e-12
                        if ~found
                            val = l1 * z(i1) + l2 * z(i2) + l3 * z(i3);
                            found = true;
                        end
                    end
                end
            end
            out(1, q) = val;
        end
    end

    if nq == 1
        vq = out(1);
        return;
    end

    dq = size(xq);
    if numel(dq) == 2 && dq(1) > 1 && dq(2) > 1
        vqm = zeros(dq(1), dq(2));
        for q = 1:nq
            r = mod(q - 1, dq(1)) + 1;
            c = floor((q - 1) / dq(1)) + 1;
            vqm(r, c) = out(1, q);
        end
        vq = vqm;
        return;
    end
    vqc = zeros(nq, 1);
    for q = 1:nq
        vqc(q) = out(1, q);
    end
    vq = vqc;
end
