function v = griddatan(points, values, xi)
%GRIDDATAN Interpolate scattered data in N dimensions (2-D subset).
%   V = GRIDDATAN(POINTS,VALUES,XI) interpolates VALUES at the query points
%   XI using linear interpolation.  POINTS is an M-by-2 matrix, VALUES is a
%   column vector and XI is a 1-by-2 point or a P-by-2 matrix.  A scalar
%   query returns a scalar; multiple queries return a column vector (MATLAB
%   R2026a shape convention).
%
%   Clean-room implementation (Delaunay + barycentric interpolation).
%   Documented gap: only two-dimensional point sets are supported.

    d = size(points);
    if numel(d) ~= 2
        error('MATLAB:griddatan:invalidInput', 'POINTS must be a matrix.');
    end
    if d(2) ~= 2
        error('MATLAB:griddatan:unsupportedDimension', 'Only two-dimensional point sets are supported.');
    end
    n = d(1);

    x = zeros(n, 1);
    y = zeros(n, 1);
    z = zeros(n, 1);
    for i = 1:n
        x(i) = points(i, 1);
        y(i) = points(i, 2);
        z(i) = values(i);
    end

    dx = size(xi);
    if numel(dx) ~= 2
        error('MATLAB:griddatan:invalidInput', 'XI must be two-dimensional.');
    end
    if dx(1) == 1
        p = 1;
    else
        p = dx(1);
    end

    if p == 1
        qx = xi(1, 1);
        qy = xi(1, 2);
        v = griddata(x, y, z, qx, qy);
        return;
    end

    xq = zeros(p, 1);
    yq = zeros(p, 1);
    for i = 1:p
        xq(i) = xi(i, 1);
        yq(i) = xi(i, 2);
    end
    vc = griddata(x, y, z, xq, yq);
    v = zeros(p, 1);
    for i = 1:p
        v(i) = vc(i);
    end
end
