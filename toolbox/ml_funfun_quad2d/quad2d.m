function q = quad2d(fun, xmin, xmax, ymin, ymax)
%QUAD2D Numerically evaluate a double integral (legacy).
%   Q = QUAD2D(FUN,XMIN,XMAX,YMIN,YMAX) integrates FUN(X,Y) over the
%   rectangle XMIN<=X<=XMAX, YMIN<=Y<=YMAX.
%
%   Clean-room implementation via a vectorized composite Simpson rule on a
%   fixed fine grid.  FUN must be vectorized.  Documented gap: the tolerance
%   option and function-valued Y limits are not supported.

    nx = 200;
    ny = 200;
    hx = (xmax - xmin) / nx;
    hy = (ymax - ymin) / ny;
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
    X = xv * ones(1, ny + 1);
    Y = ones(nx + 1, 1) * yv;
    F = fun(X, Y);
    q = sum(sum(F .* (wx * wy)));
end
