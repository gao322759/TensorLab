function k = convhulln(P)
%CONVHULLN N-dimensional convex hull (2-D subset).
%   K = CONVHULLN(P) returns the convex hull facets of the point set P
%   (one point per row).  For a two-dimensional point set, K is an
%   N-by-2 list of hull edges in counterclockwise order.
%
%   Clean-room implementation.  Documented gap: only two-dimensional point
%   sets are supported (higher dimensions require a Qhull-class algorithm
%   that is out of scope here).

    d = size(P);
    if numel(d) ~= 2
        error('MATLAB:convhulln:invalidInput', 'P must be a matrix of points.');
    end
    if d(2) ~= 2
        error('MATLAB:convhulln:unsupportedDimension', 'Only two-dimensional point sets are supported.');
    end

    x = zeros(d(1), 1);
    y = zeros(d(1), 1);
    for i = 1:d(1)
        x(i) = P(i, 1);
        y(i) = P(i, 2);
    end

    kv = convhull(x, y);
    m = numel(kv) - 1;
    k = zeros(m, 2);
    for i = 1:m
        k(i, 1) = kv(i);
        k(i, 2) = kv(i + 1);
    end
end
