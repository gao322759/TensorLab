function s = rats(x)
%RATS Rational output as a character string.
%   S = RATS(X) returns a character representation of the continued
%   fraction approximation of each element of X (the same convergents
%   computed by RAT), laid out in fixed 14-character fields: the numerator
%   is right-justified ending in column 7, a slash occupies column 8 and
%   the denominator starts in column 9. Integers are printed without a
%   slash, right-justified at column 8 (fields longer than 4 characters
%   shift right by the overflow).
%
%   Algorithm (clean-room): RAT continued-fraction convergents followed by
%   fixed-width decimal digit placement. No MathWorks sources were
%   consulted.
%
%   See also RAT.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    nx = numel(x);
    codes = zeros(1, 14 * nx + 1) + 32;
    for k = 1:nx
        xk = real(x(k));
        [nk, dk] = rat(xk);
        ni = round(real(nk));
        di = round(real(dk));
        base = 14 * (k - 1);

        neg = 0;
        if ni < 0
            neg = 1;
            ni = -ni;
        end

        % number of digits of the (absolute) numerator
        nd = 1;
        tmp = ni;
        while tmp >= 10
            nd = nd + 1;
            tmp = floor(tmp / 10);
        end

        if di == 1
            % Integer: right-justified at column 8, shifting right on
            % overflow so that at least 4 leading blanks remain.
            len = nd + neg;
            pos = 8;
            if len > 4
                pos = len + 4;
            end
            if neg == 1
                codes(base + pos - nd) = 45;
            end
            tmp = ni;
            for j = 1:nd
                dgt = mod(tmp, 10);
                codes(base + pos - j + 1) = 48 + dgt;
                tmp = (tmp - dgt) / 10;
            end
        else
            % Fraction: digits of numerator end at column 7.
            if neg == 1
                codes(base + 7 - nd) = 45;
            end
            tmp = ni;
            for j = 1:nd
                dgt = mod(tmp, 10);
                codes(base + 7 - j + 1) = 48 + dgt;
                tmp = (tmp - dgt) / 10;
            end
            codes(base + 8) = 47;
            % denominator starts at column 9
            dd = 1;
            tmp = di;
            while tmp >= 10
                dd = dd + 1;
                tmp = floor(tmp / 10);
            end
            tmp = di;
            for j = 1:dd
                dgt = mod(tmp, 10);
                codes(base + 9 + dd - j) = 48 + dgt;
                tmp = (tmp - dgt) / 10;
            end
        end
    end

    s = char(codes(1, 1:(14 * nx)));
end
