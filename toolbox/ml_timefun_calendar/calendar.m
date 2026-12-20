function C = calendar(y, m)
%CALENDAR Calendar matrix for a given month.
%   C = CALENDAR(YEAR,MONTH) returns a 6-by-7 matrix of day-of-month
%   numbers laid out as a Sunday-to-Saturday calendar; cells outside the
%   month are zero (R2026a behaviour).
%
%   Algorithm (clean-room): weekday placement of the month's days on a
%   Sunday-first grid using the kernel DATENUM/WEEKDAY. No MathWorks
%   sources were consulted.
%
%   See also EOMDATE, NWEEKDATE, DATENUM.

    if ~(strcmp(class(y), 'double') || strcmp(class(y), 'single')) || ~(strcmp(class(m), 'double') || strcmp(class(m), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~isscalar(y) || ~isscalar(m) || ~isreal(y) || ~isreal(m) || y ~= floor(y) || m ~= floor(m)
        error('MATLAB:calendar:InvalidInput', 'YEAR and MONTH must be integer scalars.');
    end

    first = datenum(y, m, 1);
    last = datenum(y, m + 1, 1) - 1;
    ndays = last - first + 1;
    wd1 = weekday(first);

    C = zeros(6, 7);
    for k = 1:ndays
        pos = wd1 - 1 + (k - 1);
        r = floor(pos / 7) + 1;
        c = mod(pos, 7) + 1;
        if r <= 6
            C(r, c) = k;
        end
    end
end
