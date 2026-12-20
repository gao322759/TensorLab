function vq = interp3(X, Y, Z, V, Xq, Yq, Zq, method)
%INTERP3 Three-dimensional data interpolation.
%   VQ = INTERP3(X,Y,Z,V,XQ,YQ,ZQ) interpolates the gridded data V (defined
%   on the meshgrid-style grids X, Y, Z) at the query points (XQ,YQ,ZQ).
%   VQ = INTERP3(...,METHOD) selects 'linear' (default) or 'nearest'.
%
%   Clean-room implementation: bracketing search plus trilinear (or nearest)
%   weights.  Documented gaps: only 'linear'/'nearest' are supported, and
%   query points must be scalars or arrays (no vector-with-dimension form).

    arguments
        X
        Y
        Z
        V
        Xq
        Yq
        Zq
        method = 'linear'
    end

    dv = size(V);
    if numel(dv) ~= 3
        error('MATLAB:interp3:invalidGrid', 'V must be a three-dimensional array.');
    end
    ny = dv(1);
    nx = dv(2);
    nz = dv(3);

    if ~(strcmp(method, 'linear') || strcmp(method, 'nearest'))
        error('MATLAB:interp3:invalidMethod', 'Only linear and nearest interpolation are supported.');
    end

    xg = zeros(1, nx);
    yg = zeros(1, ny);
    zg = zeros(1, nz);
    for i = 1:nx
        xg(1, i) = X(1, i, 1);
    end
    for i = 1:ny
        yg(1, i) = Y(i, 1, 1);
    end
    for i = 1:nz
        zg(1, i) = Z(1, 1, i);
    end

    nq = numel(Xq);
    out = zeros(1, nq + 1);
    for q = 1:nq
        if nq == 1
            xq = Xq;
            yq = Yq;
            zq = Zq;
        else
            xq = Xq(q);
            yq = Yq(q);
            zq = Zq(q);
        end

        if xq < xg(1, 1) || xq > xg(1, nx) || yq < yg(1, 1) || yq > yg(1, ny) || zq < zg(1, 1) || zq > zg(1, nz)
            out(1, q) = NaN;
        else
            ix = 1;
            for i = 1:nx - 1
                if xq >= xg(1, i) && xq <= xg(1, i + 1)
                    ix = i;
                end
            end
            iy = 1;
            for i = 1:ny - 1
                if yq >= yg(1, i) && yq <= yg(1, i + 1)
                    iy = i;
                end
            end
            iz = 1;
            for i = 1:nz - 1
                if zq >= zg(1, i) && zq <= zg(1, i + 1)
                    iz = i;
                end
            end

            if strcmp(method, 'nearest')
                fx = 0;
                fy = 0;
                fz = 0;
                if xq - xg(1, ix) > xg(1, ix + 1) - xq
                    fx = 1;
                end
                if yq - yg(1, iy) > yg(1, iy + 1) - yq
                    fy = 1;
                end
                if zq - zg(1, iz) > zg(1, iz + 1) - zq
                    fz = 1;
                end
                out(1, q) = V(iy + fy, ix + fx, iz + fz);
            else
                fx = (xq - xg(1, ix)) / (xg(1, ix + 1) - xg(1, ix));
                fy = (yq - yg(1, iy)) / (yg(1, iy + 1) - yg(1, iy));
                fz = (zq - zg(1, iz)) / (zg(1, iz + 1) - zg(1, iz));
                c000 = V(iy, ix, iz);
                c100 = V(iy, ix + 1, iz);
                c010 = V(iy + 1, ix, iz);
                c110 = V(iy + 1, ix + 1, iz);
                c001 = V(iy, ix, iz + 1);
                c101 = V(iy, ix + 1, iz + 1);
                c011 = V(iy + 1, ix, iz + 1);
                c111 = V(iy + 1, ix + 1, iz + 1);
                s000 = (1 - fx) * (1 - fy) * (1 - fz);
                s100 = fx * (1 - fy) * (1 - fz);
                s010 = (1 - fx) * fy * (1 - fz);
                s110 = fx * fy * (1 - fz);
                s001 = (1 - fx) * (1 - fy) * fz;
                s101 = fx * (1 - fy) * fz;
                s011 = (1 - fx) * fy * fz;
                s111 = fx * fy * fz;
                out(1, q) = c000 * s000 + c100 * s100 + c010 * s010 + c110 * s110 + c001 * s001 + c101 * s101 + c011 * s011 + c111 * s111;
            end
        end
    end

    if nq == 1
        vq = out(1);
        return;
    end

    dq = size(Xq);
    if numel(dq) == 2
        if dq(1) > 1 && dq(2) > 1
            vqm = zeros(dq(1), dq(2));
            for q = 1:nq
                r = mod(q - 1, dq(1)) + 1;
                c = floor((q - 1) / dq(1)) + 1;
                vqm(r, c) = out(1, q);
            end
            vq = vqm;
            return;
        end
        if dq(1) == 1
            vq = out(1, 1:nq);
            return;
        end
        vqc = zeros(dq(1), 1);
        for q = 1:nq
            vqc(q) = out(1, q);
        end
        vq = vqc;
        return;
    end
    vq = out;
end
