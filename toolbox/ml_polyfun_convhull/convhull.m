function [k, area] = convhull(x, y)
%CONVHULL Convex hull of a set of 2-D points.
%   K = CONVHULL(X,Y) returns the indices of the convex hull vertices in
%   counterclockwise order, with the first index repeated at the end.
%   K = CONVHULL(P) accepts an M-by-2 point matrix.  [K,A] = CONVHULL(...)
%   also returns the hull area.
%
%   Clean-room implementation: Andrew's monotone chain (Computational
%   Geometry in C, O'Rourke, ch. 3) with collinear points removed.
%   Documented gap: three-dimensional point sets are not supported.

    arguments
        x
        y = []
    end

    if numel(y) == 0
        d = size(x);
        if numel(d) ~= 2
            error('MATLAB:convhull:invalidInput', 'P must be a matrix of points.');
        end
        if d(2) ~= 2
            error('MATLAB:convhull:unsupportedDimension', 'Only two-dimensional point sets are supported.');
        end
        n = d(1);
        xv = zeros(n, 1);
        yv = zeros(n, 1);
        for i = 1:n
            xv(i) = x(i, 1);
            yv(i) = x(i, 2);
        end
    else
        n = numel(x);
        xv = zeros(n, 1);
        yv = zeros(n, 1);
        for i = 1:n
            xv(i) = x(i);
            yv(i) = y(i);
        end
    end

    if n < 3
        error('MATLAB:convhull:NotEnoughPtsConvhullErrId', 'At least three points are required.');
    end

    P = zeros(n, 3);
    for i = 1:n
        P(i, 1) = xv(i);
        P(i, 2) = yv(i);
        P(i, 3) = i;
    end
    S = sortrows(P);

    lower = zeros(n, 1);
    nl = 0;
    for i = 1:n
        keepGoing = true;
        while nl >= 2 && keepGoing
            a = lower(nl - 1);
            b = lower(nl);
            cr = (S(b, 1) - S(a, 1)) * (S(i, 2) - S(a, 2)) - (S(b, 2) - S(a, 2)) * (S(i, 1) - S(a, 1));
            if cr <= 0
                nl = nl - 1;
            else
                keepGoing = false;
            end
        end
        nl = nl + 1;
        lower(nl) = i;
    end

    upper = zeros(n, 1);
    nu = 0;
    for i = n:-1:1
        keepGoing = true;
        while nu >= 2 && keepGoing
            a = upper(nu - 1);
            b = upper(nu);
            cr = (S(b, 1) - S(a, 1)) * (S(i, 2) - S(a, 2)) - (S(b, 2) - S(a, 2)) * (S(i, 1) - S(a, 1));
            if cr <= 0
                nu = nu - 1;
            else
                keepGoing = false;
            end
        end
        nu = nu + 1;
        upper(nu) = i;
    end

    m = nl + nu - 2;
    hull = zeros(m, 1);
    for i = 1:nl - 1
        hull(i) = lower(i);
    end
    for i = 1:nu - 1
        hull(nl - 1 + i) = upper(i);
    end

    % MATLAB starts the cycle at the first input point that lies on the hull
    % (i.e. the smallest original index among the hull vertices).
    startPos = 1;
    minIdx = S(hull(1), 3);
    for i = 2:m
        if S(hull(i), 3) < minIdx
            minIdx = S(hull(i), 3);
            startPos = i;
        end
    end
    rot = zeros(m, 1);
    for i = 1:m
        j = startPos + i - 1;
        if j > m
            j = j - m;
        end
        rot(i) = hull(j);
    end
    hull = rot;

    k = zeros(m + 1, 1);
    for i = 1:m
        k(i) = S(hull(i), 3);
    end
    k(m + 1) = S(hull(1), 3);

    a2 = 0;
    for i = 1:m
        j = i + 1;
        if j > m
            j = 1;
        end
        a2 = a2 + S(hull(i), 1) * S(hull(j), 2) - S(hull(j), 1) * S(hull(i), 2);
    end
    area = abs(a2) / 2;
end
