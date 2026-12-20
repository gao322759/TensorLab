function vq = interpn(x1, x2, V, y1, y2)
%INTERPN Interpolation on an N-D grid (2-D grid-vector subset).
%   VQ = INTERPN(X1,X2,V,Y1,Y2) interpolates V on the rectilinear grid
%   defined by the vectors X1 and X2 at the query points (Y1,Y2).  V must be
%   NUMEL(X1)-by-NUMEL(X2) (ndgrid convention, as in MATLAB).  Linear
%   interpolation is used.
%
%   Clean-room implementation.  Documented gaps: only the two-dimensional
%   grid-vector form is supported (the kernel cannot dispatch on a variable
%   number of inputs, so 1-D and N-D forms are unavailable).

    dv = size(V);
    if numel(dv) ~= 2
        error('MATLAB:interpn:invalidGrid', 'V must be a matrix.');
    end
    n1 = dv(1);
    n2 = dv(2);
    if numel(x1) ~= n1 || numel(x2) ~= n2
        error('MATLAB:interpn:gridSizeMismatch', 'Grid vectors must match the size of V.');
    end

    nq = numel(y1);
    out = zeros(1, nq + 1);
    for q = 1:nq
        if nq == 1
            qx = y1;
            qy = y2;
        else
            qx = y1(q);
            qy = y2(q);
        end

        if qx < x1(1) || qx > x1(n1) || qy < x2(1) || qy > x2(n2)
            out(1, q) = NaN;
        else
            i1 = 1;
            for i = 1:n1 - 1
                if qx >= x1(i) && qx <= x1(i + 1)
                    i1 = i;
                end
            end
            i2 = 1;
            for i = 1:n2 - 1
                if qy >= x2(i) && qy <= x2(i + 1)
                    i2 = i;
                end
            end
            fx = (qx - x1(i1)) / (x1(i1 + 1) - x1(i1));
            fy = (qy - x2(i2)) / (x2(i2 + 1) - x2(i2));
            c00 = V(i1, i2);
            c10 = V(i1 + 1, i2);
            c01 = V(i1, i2 + 1);
            c11 = V(i1 + 1, i2 + 1);
            out(1, q) = c00 * (1 - fx) * (1 - fy) + c10 * fx * (1 - fy) + c01 * (1 - fx) * fy + c11 * fx * fy;
        end
    end

    if nq == 1
        vq = out(1);
        return;
    end
    dq = size(y1);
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
    if numel(dq) == 2 && dq(1) == 1
        vq = out(1, 1:nq);
        return;
    end
    vqc = zeros(nq, 1);
    for q = 1:nq
        vqc(q) = out(1, q);
    end
    vq = vqc;
end
