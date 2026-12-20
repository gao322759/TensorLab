function e = m2xdate(d)
%M2XDATE Convert MATLAB serial date numbers to Excel serial dates.
%   E = M2XDATE(D) converts a MATLAB serial date number to the Microsoft
%   Excel serial date number using the fixed offset 693960 (Excel day 1 is
%   1900-01-01 and Excel carries the fictitious 1900-02-29 leap day).
%
%   Algorithm (clean-room): fixed serial-date offset (public Excel date
%   system description). No MathWorks sources were consulted.
%
%   Note: dates before 1900-03-01 (Excel serial < 61) are a documented gap.
%
%   See also X2MDATE, DATENUM.

    if ~(strcmp(class(d), 'double') || strcmp(class(d), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    e = d - 693960;
end
