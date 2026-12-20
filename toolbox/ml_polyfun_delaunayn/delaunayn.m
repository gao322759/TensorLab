function t = delaunayn(P)
%DELAUNAYN N-dimensional Delaunay triangulation (2-D subset).
%   T = DELAUNAYN(P) returns the Delaunay triangulation of the point set P
%   (one point per row).  For a two-dimensional point set T is M-by-3.
%
%   Clean-room implementation.  Documented gap: only two-dimensional point
%   sets are supported.

    d = size(P);
    if numel(d) ~= 2
        error('MATLAB:delaunayn:invalidInput', 'P must be a matrix of points.');
    end
    if d(2) ~= 2
        error('MATLAB:delaunayn:unsupportedDimension', 'Only two-dimensional point sets are supported.');
    end

    x = zeros(d(1), 1);
    y = zeros(d(1), 1);
    for i = 1:d(1)
        x(i) = P(i, 1);
        y(i) = P(i, 2);
    end
    t = delaunay(x, y);
end
