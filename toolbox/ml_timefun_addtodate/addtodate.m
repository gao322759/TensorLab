function d = addtodate(d, q, units)
%ADDTODATE Add a quantity to a serial date number.
%   D = ADDTODATE(D, Q, UNITS) adds Q units to the date number D. UNITS is
%   one of 'year', 'month', 'day', 'hour', 'minute' or 'second'. Month and
%   year additions clamp the day of month to the end of the resulting
%   month, as calendar arithmetic requires.
%
%   Algorithm (clean-room): calendar arithmetic on the DATEVEC components
%   with end-of-month clamping. No MathWorks sources were consulted.
%
%   See also EOMDATE, DATEVEC, DATENUM.

    if ~(strcmp(class(d), 'double') || strcmp(class(d), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(isscalar(q) && isreal(q))
        error('MATLAB:addtodate:Quantity', 'Q must be a real scalar.');
    end
    if ~strcmp(class(units), 'char')
        error('MATLAB:addtodate:Units', 'UNITS must be a character vector.');
    end

    if strcmp(units, 'month') || strcmp(units, 'year')
        [yr, mo, dy, hh, mi, ss] = datevec(d);
        if strcmp(units, 'month')
            mo = mo + q;
            yr = yr + floor((mo - 1) / 12);
            mo = mod(mo - 1, 12) + 1;
        else
            yr = yr + q;
        end
        [ly, lm, ld, lh, li, ls] = datevec(datenum(yr, mo + 1, 1) - 1);
        if dy > ld
            dy = ld;
        end
        d = datenum(yr, mo, dy, hh, mi, ss);
    elseif strcmp(units, 'day')
        d = d + q;
    elseif strcmp(units, 'hour')
        d = d + q / 24;
    elseif strcmp(units, 'minute')
        d = d + q / 1440;
    elseif strcmp(units, 'second')
        d = d + q / 86400;
    else
        error('MATLAB:addtodate:Units', 'UNITS must be one of year, month, day, hour, minute or second.');
    end
end
