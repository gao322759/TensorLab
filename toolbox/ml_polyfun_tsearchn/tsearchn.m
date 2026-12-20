function [t, Xb] = tsearchn(X, TRI, XI)
%TSEARCHN Search for the triangle containing a query point (2-D subset).
%   [T,XB] = TSEARCHN(X,TRI,XI) returns the index of the triangle in TRI
%   that contains each query point (NaN when outside) and the barycentric
%   coordinates XB.  X is an M-by-2 point matrix, TRI an N-by-3 triangle
%   matrix, XI a 1-by-2 or P-by-2 query matrix.
%
%   Clean-room implementation (barycentric point-in-triangle test).
%   Documented gap: only two-dimensional triangulations are supported.

    dx = size(X);
    if numel(dx) ~= 2 || dx(2) ~= 2
        error('MATLAB:tsearchn:unsupportedDimension', 'Only two-dimensional point sets are supported.');
    end
    dt = size(TRI);
    if numel(dt) ~= 2 || dt(2) ~= 3
        error('MATLAB:tsearchn:invalidTriangulation', 'TRI must be an N-by-3 triangle matrix.');
    end
    dxq = size(XI);
    if numel(dxq) ~= 2
        error('MATLAB:tsearchn:invalidInput', 'XI must be two-dimensional.');
    end
    if dxq(1) == 1
        p = 1;
    else
        p = dxq(1);
    end

    nt = dt(1);
    if p == 1
        qx = XI(1, 1);
        qy = XI(1, 2);
        found = false;
        ti = NaN;
        l1 = 0;
        l2 = 0;
        l3 = 0;
        for i = 1:nt
            i1 = TRI(i, 1);
            i2 = TRI(i, 2);
            i3 = TRI(i, 3);
            x1 = X(i1, 1);
            y1 = X(i1, 2);
            x2 = X(i2, 1);
            y2 = X(i2, 2);
            x3 = X(i3, 1);
            y3 = X(i3, 2);
            den = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3);
            if den ~= 0
                b1 = ((y2 - y3) * (qx - x3) + (x3 - x2) * (qy - y3)) / den;
                b2 = ((y3 - y1) * (qx - x3) + (x1 - x3) * (qy - y3)) / den;
                b3 = 1 - b1 - b2;
                if b1 >= -1e-12 && b2 >= -1e-12 && b3 >= -1e-12
                    if ~found
                        ti = i;
                        l1 = b1;
                        l2 = b2;
                        l3 = b3;
                        found = true;
                    end
                end
            end
        end
        t = ti;
        Xb = [l1 l2 l3];
        return;
    end

    t = zeros(p, 1);
    Xb = zeros(p, 3);
    for j = 1:p
        qx = XI(j, 1);
        qy = XI(j, 2);
        found = false;
        ti = NaN;
        l1 = 0;
        l2 = 0;
        l3 = 0;
        for i = 1:nt
            i1 = TRI(i, 1);
            i2 = TRI(i, 2);
            i3 = TRI(i, 3);
            x1 = X(i1, 1);
            y1 = X(i1, 2);
            x2 = X(i2, 1);
            y2 = X(i2, 2);
            x3 = X(i3, 1);
            y3 = X(i3, 2);
            den = (y2 - y3) * (x1 - x3) + (x3 - x2) * (y1 - y3);
            if den ~= 0
                b1 = ((y2 - y3) * (qx - x3) + (x3 - x2) * (qy - y3)) / den;
                b2 = ((y3 - y1) * (qx - x3) + (x1 - x3) * (qy - y3)) / den;
                b3 = 1 - b1 - b2;
                if b1 >= -1e-12 && b2 >= -1e-12 && b3 >= -1e-12
                    if ~found
                        ti = i;
                        l1 = b1;
                        l2 = b2;
                        l3 = b3;
                        found = true;
                    end
                end
            end
        end
        t(j) = ti;
        Xb(j, 1) = l1;
        Xb(j, 2) = l2;
        Xb(j, 3) = l3;
    end
end
