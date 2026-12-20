function d = x2mdate(e)
%X2MDATE Convert Excel serial dates to MATLAB serial date numbers.
%   D = X2MDATE(E) converts a Microsoft Excel serial date number to the
%   MATLAB serial date number using the fixed offset 693960 (Excel day 1 is
%   1900-01-01 and Excel carries the fictitious 1900-02-29 leap day).
%
%   Algorithm (clean-room): fixed serial-date offset (public Excel date
%   system description). No MathWorks sources were consulted.
%
%   Note: Excel serials below 61 (before 1900-03-01) are a documented gap.
%
%   See also M2XDATE, DATENUM.

    if ~(strcmp(class(e), 'double') || strcmp(class(e), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    d = e + 693960;
end
