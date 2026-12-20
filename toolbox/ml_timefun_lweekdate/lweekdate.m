function d = lweekdate(weekdayn, y, m)
%LWEEKDATE Last specified weekday of a month.
%   D = LWEEKDATE(WEEKDAYN,YEAR,MONTH) returns the serial date number of
%   the last WEEKDAYN in the month, where WEEKDAYN is 1 (Sunday) through
%   7 (Saturday).
%
%   Algorithm (clean-room): step back from the last day of the month by
%   the weekday difference modulo 7. No MathWorks sources were consulted.
%
%   See also NWEEKDATE, EOMDATE, WEEKDAY.

    if ~(strcmp(class(y), 'double') || strcmp(class(y), 'single')) || ~(strcmp(class(m), 'double') || strcmp(class(m), 'single')) || ~(strcmp(class(weekdayn), 'double') || strcmp(class(weekdayn), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    last = datenum(y, m + 1, 1) - 1;
    wd = weekday(last);
    d = last - mod(wd - weekdayn, 7);
end
