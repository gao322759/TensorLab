function v = hex2num(s)
%HEX2NUM Convert IEEE hexadecimal string to double.
%   V = HEX2NUM(S) converts the 16-character IEEE 754 double representation
%   in S to the corresponding double value.
%
%   Clean-room implementation of the IEEE 754-1985 binary64 layout
%   (sign 1 bit, exponent 11 bits, fraction 52 bits).

    if ~strcmp(class(s), 'char')
        error('MATLAB:hex2num:invalidInput', 'Input must be a character vector.');
    end
    d = double(upper(s));
    n = numel(d);
    if n ~= 16
        error('MATLAB:hex2num:invalidLength', 'Input must contain 16 hexadecimal digits.');
    end

    dv = zeros(1, n);
    for i = 1:n
        c = d(i);
        if c >= 48 && c <= 57
            dv(i) = c - 48;
        elseif c >= 65 && c <= 70
            dv(i) = c - 55;
        else
            error('MATLAB:hex2num:invalidDigit', 'Input must contain only hexadecimal digits.');
        end
    end

    sign = 0;
    if dv(1) >= 8
        sign = 1;
        dv(1) = dv(1) - 8;
    end
    ev = dv(1) * 256 + dv(2) * 16 + dv(3);

    mant = 0;
    for i = 4:16
        mant = mant * 16 + dv(i);
    end

    if ev == 0
        v = mant * 2 ^ (-1074);
    elseif ev == 2047
        if mant == 0
            v = Inf;
        else
            v = NaN;
        end
    else
        v = (1 + mant / 4503599627370496) * 2 ^ (ev - 1023);
    end
    if sign == 1
        v = -v;
    end
end
