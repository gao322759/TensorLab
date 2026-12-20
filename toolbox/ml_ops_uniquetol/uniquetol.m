function c = uniquetol(A, tol)
%UNIQUETOL Unique values within tolerance.
%   C = UNIQUETOL(A,TOL) returns the unique values of A (sorted, as a
%   column vector) where two values u and v are treated as equal when
%   ABS(u-v) <= TOL*MAX(ABS(u),ABS(v)). Real input only.
%
%   Algorithm (clean-room): insertion sort followed by a single grouped
%   scan with the relative tolerance rule above. No MathWorks sources were
%   consulted.
%
%   See also ALLUNIQUE, NUMUNIQUE, UNIQUE.

    if ~(strcmp(class(A), 'double') || strcmp(class(A), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~isreal(A)
        error('MATLAB:uniquetol:ComplexInput', 'Complex input is not supported.');
    end
    if ~(isnumeric(tol) && isscalar(tol) && isreal(tol)) || tol < 0
        error('MATLAB:uniquetol:TolArg', 'TOL must be a nonnegative real scalar.');
    end

    n = numel(A);
    v = zeros(1, n + 1);
    for i = 1:n
        key = real(A(i));
        j = i - 1;
        while j >= 1 && v(j) > key
            v(j + 1) = v(j);
            j = j - 1;
        end
        v(j + 1) = key;
    end

    cv = zeros(n + 1, 1);
    m = 0;
    for i = 1:n
        keep = 0;
        if m == 0
            keep = 1;
        else
            d = abs(v(i) - cv(m, 1));
            lim = tol * max(abs(v(i)), abs(cv(m, 1)));
            if d > lim
                keep = 1;
            end
        end
        if keep == 1
            m = m + 1;
            cv(m, 1) = v(i);
        end
    end

    c = cv(1:m, 1);
    if size(A, 2) > 1
        c = c.';
    end
end
