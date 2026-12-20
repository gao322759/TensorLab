function y = islocalmin(v)
%ISLOCALMIN Find local minima.
%   Y = ISLOCALMIN(V) returns a logical array that is true at strict local
%   minima and at the first element of a flat plateau that is strictly lower
%   than its surrounding samples (MATLAB R2026a behaviour).  Endpoints are
%   false.
%
%   Clean-room implementation of the documented neighbour comparison.

    n = numel(v);
    y = zeros(n, 1);
    for i = 2:n - 1
        vi = v(i);
        if vi < v(i - 1)
            atStart = true;
            if i > 2
                if v(i - 1) == vi
                    atStart = false;
                end
            end
            if atStart
                j = i;
                stillFlat = true;
                while j < n && stillFlat
                    if v(j + 1) == vi
                        j = j + 1;
                    else
                        stillFlat = false;
                    end
                end
                rightOk = false;
                if j < n
                    if v(j + 1) > vi
                        rightOk = true;
                    end
                end
                if rightOk
                    y(i) = 1;
                end
            end
        end
    end
    y = y > 0;
    d = size(v);
    if numel(d) == 2 && d(1) == 1 && d(2) > 1
        y = y';
    end
end
