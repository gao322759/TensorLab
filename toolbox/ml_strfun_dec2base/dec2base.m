function s = dec2base(d, base)
%DEC2BASE Convert decimal integer to base-B string.
%   S = DEC2BASE(D,BASE) returns the base-B representation of the
%   nonnegative integer D as an uppercase character vector.
%
%   Clean-room implementation of the positional numeral system.

    if d < 0
        error('MATLAB:dec2base:negativeInput', 'D must be nonnegative.');
    end
    if base < 2 || base > 36
        error('MATLAB:dec2base:invalidBase', 'Base must be between 2 and 36.');
    end
    di = floor(d);
    if di == 0
        s = '0';
        return;
    end
    digits = zeros(1, 64);
    n = 0;
    while di > 0
        n = n + 1;
        digits(n) = mod(di, base);
        di = floor(di / base);
    end
    if n == 1
        dv = digits(1);
        if dv < 10
            s = char(48 + dv);
        else
            s = char(55 + dv);
        end
        return;
    end
    codes = zeros(1, n);
    for i = 1:n
        dv = digits(n - i + 1);
        if dv < 10
            codes(i) = 48 + dv;
        else
            codes(i) = 55 + dv;
        end
    end
    s = char(codes);
end
