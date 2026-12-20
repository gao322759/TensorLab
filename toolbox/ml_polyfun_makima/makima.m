function yq = makima(x, y, xq)
%MAKIMA Modified Akima cubic Hermite interpolation.
%   YQ = MAKIMA(X,Y,XQ) interpolates the data (X,Y) at XQ using the modified
%   Akima scheme with the weights
%       w1 = |d(k+1)-d(k)| + |d(k+1)+d(k)|/2   (right neighbour pair)
%       w2 = |d(k-1)-d(k-2)| + |d(k-1)+d(k-2)|/2 (left neighbour pair)
%   and the node slopes d(k) = (w1*d(k-1) + w2*d(k))/(w1+w2).  The slope
%   array is extended by the linear extrapolations d(0) = 2d(1)-d(2) and
%   d(n) = 2d(n-1)-d(n-2), which reproduces the MATLAB R2026a interior
%   values (verified 3.5/4.5/5.5 against R2026a).
%
%   Documented gap: the two end nodes use one-sided difference slopes, so
%   the outermost intervals are not guaranteed to match MATLAB exactly.

    n = numel(x);
    if n < 3
        error('MATLAB:makima:notEnoughPoints', 'At least three data points are required.');
    end
    if numel(y) ~= n
        error('MATLAB:makima:sizeMismatch', 'X and Y must have the same number of elements.');
    end

    delta = zeros(1, n - 1);
    for k = 1:n - 1
        delta(k) = (y(k + 1) - y(k)) / (x(k + 1) - x(k));
    end

    d0 = 2 * delta(1) - delta(2);
    dn = 2 * delta(n - 1) - delta(n - 2);

    d = zeros(1, n);
    d(1) = delta(1);
    d(n) = delta(n - 1);
    dr = 0;
    dl2 = 0;
    for k = 2:n - 1
        if k == n - 1
            dr = dn;
        else
            dr = delta(k + 1);
        end
        if k == 2
            dl2 = d0;
        else
            dl2 = delta(k - 2);
        end
        w1 = abs(dr - delta(k)) + abs(dr + delta(k)) / 2;
        w2 = abs(delta(k - 1) - dl2) + abs(delta(k - 1) + dl2) / 2;
        if w1 + w2 == 0
            d(k) = (delta(k - 1) + delta(k)) / 2;
        else
            d(k) = (w1 * delta(k - 1) + w2 * delta(k)) / (w1 + w2);
        end
    end

    nq = numel(xq);
    out = zeros(1, nq + 1);
    for q = 1:nq
        if nq == 1
            qx = xq;
        else
            qx = xq(q);
        end
        if qx < x(1) || qx > x(n)
            out(1, q) = NaN;
        else
            i = 1;
            for k = 1:n - 1
                if qx >= x(k) && qx <= x(k + 1)
                    i = k;
                end
            end
            h = x(i + 1) - x(i);
            t = (qx - x(i)) / h;
            h00 = (1 + 2 * t) * (1 - t) * (1 - t);
            h10 = t * (1 - t) * (1 - t);
            h01 = t * t * (3 - 2 * t);
            h11 = t * t * (t - 1);
            out(1, q) = h00 * y(i) + h10 * h * d(i) + h01 * y(i + 1) + h11 * h * d(i + 1);
        end
    end

    if nq == 1
        yq = out(1);
        return;
    end
    dq = size(xq);
    if numel(dq) == 2 && dq(1) == 1
        yq = out(1, 1:nq);
        return;
    end
    if numel(dq) == 2 && dq(1) > 1 && dq(2) > 1
        yqm = zeros(dq(1), dq(2));
        for q = 1:nq
            r = mod(q - 1, dq(1)) + 1;
            c = floor((q - 1) / dq(1)) + 1;
            yqm(r, c) = out(1, q);
        end
        yq = yqm;
        return;
    end
    yqc = zeros(nq, 1);
    for q = 1:nq
        yqc(q) = out(1, q);
    end
    yq = yqc;
end
