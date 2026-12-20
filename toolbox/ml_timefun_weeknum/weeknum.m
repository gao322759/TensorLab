function w = weeknum(d)
%WEEKNUM Week of the year.
%   W = WEEKNUM(D) returns the week of the year for each date number in D,
%   using Sunday as the first day of the week and week 1 as the first week
%   that contains January 1 (R2026a default).
%
%   Algorithm (clean-room): align the first Sunday of the year and divide
%   the day difference by seven (calendar arithmetic through the kernel
%   DATEVEC/WEEKDAY). The week-start options are a documented gap (the
%   kernel cannot dispatch on a variable number of input arguments).
%   No MathWorks sources were consulted.
%
%   See also QUARTER, MONTHS, WEEKDAY.

    if ~(strcmp(class(d), 'double') || strcmp(class(d), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    [yy, mm, dd, hh, mi, ss] = datevec(d);
    n = numel(d);
    wv = zeros(1, n + 1);
    for k = 1:n
        jan1 = datenum(yy(k), 1, 1);
        wd1 = weekday(jan1);
        wstart = jan1 - (wd1 - 1);
        wv(1, k) = floor((d(k) - wstart) / 7) + 1;
    end
    w = wv(1, 1:n);
    if n > 1
        w = reshape(w, size(d));
    end
end
