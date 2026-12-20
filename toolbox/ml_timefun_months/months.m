function m = months(d1, d2)
%MONTHS Number of whole months between dates.
%   M = MONTHS(D1,D2) returns the number of whole calendar months between
%   the date numbers D1 and D2 (negative when D2 precedes D1).
%
%   Algorithm (clean-room): year/month difference from DATEVEC, reduced by
%   one when the day of month has not been reached yet. No MathWorks
%   sources were consulted.
%
%   See also WEEKNUMS, QUARTER, DATEVEC.

    if ~(strcmp(class(d1), 'double') || strcmp(class(d1), 'single')) || ~(strcmp(class(d2), 'double') || strcmp(class(d2), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if numel(d1) ~= numel(d2)
        error('MATLAB:months:SizeMismatch', 'Inputs must have the same number of elements.');
    end

    n = numel(d1);
    mv = zeros(1, n + 1);
    for k = 1:n
        a = d1(k);
        b = d2(k);
        sg = 1;
        if a > b
            sg = -1;
            tmpd = a;
            a = b;
            b = tmpd;
        end
        [ya, ma, da, h1, i1, s1] = datevec(a);
        [yb, mb, db, h2, i2, s2] = datevec(b);
        cnt = 12 * (yb - ya) + (mb - ma);
        if db < da
            cnt = cnt - 1;
        end
        mv(1, k) = sg * cnt;
    end
    m = mv(1, 1:n);
    if n > 1
        m = reshape(m, size(d1));
    end
end
