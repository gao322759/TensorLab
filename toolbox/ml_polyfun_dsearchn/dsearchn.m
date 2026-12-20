function [k, d] = dsearchn(X, XI)
%DSEARCHN Nearest point search.
%   K = DSEARCHN(X,XI) returns the indices of the closest points in X to the
%   query points XI.  X is an M-by-N matrix of M points (one per row); XI is
%   a 1-by-N point or a P-by-N matrix of query points.  [K,D] = DSEARCHN(...)
%   also returns the Euclidean distances.
%
%   Clean-room implementation: exhaustive search.  Documented gaps: the
%   Delaunay-accelerated T argument of MATLAB is not supported, and the 1-D
%   special case is not supported.

    sd = size(X);
    m = sd(1);
    n = sd(2);
    sq = size(XI);
    if numel(sq) ~= 2
        error('MATLAB:dsearchn:invalidSize', 'Query points must be two-dimensional.');
    end
    if sq(1) == 1
        p = 1;
    else
        p = sq(1);
    end
    if n < 2
        error('MATLAB:dsearchn:invalidSize', 'Point sets must have at least two coordinates.');
    end

    q = zeros(1, n);
    if p == 1
        for c = 1:n
            q(1, c) = XI(1, c);
        end
        best = Inf;
        bidx = 1;
        for i = 1:m
            s = 0;
            for c = 1:n
                dv = X(i, c) - q(1, c);
                s = s + dv * dv;
            end
            if s < best
                best = s;
                bidx = i;
            end
        end
        k = bidx;
        d = sqrt(best);
        return;
    end

    k = zeros(p, 1);
    d = zeros(p, 1);
    for j = 1:p
        for c = 1:n
            q(1, c) = XI(j, c);
        end
        best = Inf;
        bidx = 1;
        for i = 1:m
            s = 0;
            for c = 1:n
                dv = X(i, c) - q(1, c);
                s = s + dv * dv;
            end
            if s < best
                best = s;
                bidx = i;
            end
        end
        k(j) = bidx;
        d(j) = sqrt(best);
    end
end
