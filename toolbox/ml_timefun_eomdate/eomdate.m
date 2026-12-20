function d = eomdate(y, m)
%EOMDATE Last day of the month.
%   D = EOMDATE(YEAR,MONTH) returns the MATLAB serial date number of the
%   last day of the specified month.
%
%   Algorithm (clean-room): first day of the following month minus one
%   (calendar arithmetic through the kernel DATENUM). No MathWorks sources
%   were consulted.
%
%   See also NWEEKDATE, LWEEKDATE, DATENUM.

    if ~(strcmp(class(y), 'double') || strcmp(class(y), 'single')) || ~(strcmp(class(m), 'double') || strcmp(class(m), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~isscalar(y) || ~isscalar(m) || ~isreal(y) || ~isreal(m) || y ~= floor(y) || m ~= floor(m)
        error('MATLAB:eomdate:InvalidInput', 'YEAR and MONTH must be integer scalars.');
    end

    d = datenum(y, m + 1, 1) - 1;
end
