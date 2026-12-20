function q = quarter(d)
%QUARTER Quarter of the year.
%   Q = QUARTER(D) returns the calendar quarter (1 to 4) of each date
%   number in D.
%
%   Algorithm (clean-room): quarter = FLOOR((MONTH-1)/3)+1 using the kernel
%   DATEVEC month component. No MathWorks sources were consulted.
%
%   See also MONTHS, WEEKNUMS, DATEVEC.

    if ~(strcmp(class(d), 'double') || strcmp(class(d), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    [yy, mm, dd, hh, mi, ss] = datevec(d);
    n = numel(d);
    qv = zeros(1, n + 1);
    for k = 1:n
        mth = mm(k);
        qv(1, k) = floor((mth - 1) / 3) + 1;
    end
    q = qv(1, 1:n);
    if n > 1
        q = reshape(q, size(d));
    end
end
