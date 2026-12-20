function q = triplequad(fun, xmin, xmax, ymin, ymax, zmin, zmax)
%TRIPLEQUAD Numerically evaluate a triple integral.
%   Q = TRIPLEQUAD(FUN,XMIN,XMAX,YMIN,YMAX,ZMIN,ZMAX) integrates FUN(X,Y,Z)
%   over the box defined by the given limits.
%
%   Clean-room implementation: Simpson rule in Z of a vectorized Simpson rule
%   in (X,Y) on a fixed fine grid.  FUN must be vectorized in X and Y.
%   Documented gap: the tolerance option is not supported.

    nx = 120;
    ny = 120;
    nz = 60;
    hx = (xmax - xmin) / nx;
    hy = (ymax - ymin) / ny;
    hz = (zmax - zmin) / nz;
    xv = xmin + (0:nx)' * hx;
    yv = ymin + (0:ny) * hy;
    wx = ones(nx + 1, 1);
    wx(2:2:nx) = 4;
    if nx >= 3
        wx(3:2:nx - 1) = 2;
    end
    wx = wx * (hx / 3);
    wy = ones(1, ny + 1);
    wy(2:2:ny) = 4;
    if ny >= 3
        wy(3:2:ny - 1) = 2;
    end
    wy = wy * (hy / 3);
    wz = ones(nz + 1, 1);
    wz(2:2:nz) = 4;
    if nz >= 3
        wz(3:2:nz - 1) = 2;
    end
    wz = wz * (hz / 3);
    X = xv * ones(1, ny + 1);
    Y = ones(nx + 1, 1) * yv;
    W = wx * wy;
    vals = zeros(nz + 1, 1);
    for k = 1:(nz + 1)
        zk = zmin + (k - 1) * hz;
        F = fun(X, Y, zk);
        vals(k) = sum(sum(F .* W));
    end
    q = sum(wz .* vals);
end
