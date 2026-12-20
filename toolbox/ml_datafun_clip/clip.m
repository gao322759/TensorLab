function y = clip(A, lower, upper)
%CLIP Clamp values to an interval.
%   Y = CLIP(A,LOWER,UPPER) returns A with every element clamped to
%   [LOWER,UPPER].  All three inputs are required (MATLAB R2026a).
%
%   Clean-room implementation of the documented elementwise clamp.

    n = numel(A);
    d = size(A);
    if numel(d) == 2 && d(1) > 1 && d(2) > 1
        y = zeros(d(1), d(2));
        for i = 1:d(1)
            for j = 1:d(2)
                v = A(i, j);
                if v < lower
                    v = lower;
                end
                if v > upper
                    v = upper;
                end
                y(i, j) = v;
            end
        end
        return;
    end
    if n == 1
        v = A;
        if v < lower
            v = lower;
        end
        if v > upper
            v = upper;
        end
        y = v;
        return;
    end
    y = zeros(n, 1);
    for i = 1:n
        v = A(i);
        if v < lower
            v = lower;
        end
        if v > upper
            v = upper;
        end
        y(i) = v;
    end
    d = size(A);
    if numel(d) == 2 && d(1) == 1 && d(2) > 1
        y = y';
    end
end
