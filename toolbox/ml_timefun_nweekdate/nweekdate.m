function d = nweekdate(n, weekdayn, y, m)
%NWEEKDATE Nth specified weekday of a month.
%   D = NWEEKDATE(N,WEEKDAYN,YEAR,MONTH) returns the serial date number of
%   the N-th WEEKDAYN in the month, where WEEKDAYN is 1 (Sunday) through
%   7 (Saturday).
%
%   Algorithm (clean-room): place the first WEEKDAYN of the month and add
%   seven days per further occurrence. No MathWorks sources were consulted.
%
%   See also LWEEKDATE, EOMDATE, WEEKDAY.

    if ~(strcmp(class(y), 'double') || strcmp(class(y), 'single')) || ~(strcmp(class(m), 'double') || strcmp(class(m), 'single')) || ~(strcmp(class(n), 'double') || strcmp(class(n), 'single')) || ~(strcmp(class(weekdayn), 'double') || strcmp(class(weekdayn), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if n < 1 || n ~= floor(n)
        error('MATLAB:nweekdate:InvalidN', 'N must be a positive integer.');
    end

    first = datenum(y, m, 1);
    wd1 = weekday(first);
    d = first + mod(weekdayn - wd1, 7) + 7 * (n - 1);
    last = datenum(y, m + 1, 1) - 1;
    if d > last
        error('MATLAB:nweekdate:InvalidDate', 'The requested weekday occurrence does not exist in that month.');
    end
end
