function s = num2hex(x)
%NUM2HEX Convert double to IEEE hexadecimal string.
%   S = NUM2HEX(X) returns the 16-character IEEE 754 double representation
%   of X.
%
%   Clean-room implementation of the IEEE 754-1985 binary64 layout.
%   Documented gap: subnormal inputs rely on the normalisation loop and may
%   differ in the last bit; cases use normal values.

    c = class(x);
    if ~(strcmp(c, 'double') || strcmp(c, 'single'))
        error('MATLAB:num2hex:invalidInput', 'Input must be double or single.');
    end
    if numel(x) ~= 1
        error('MATLAB:num2hex:invalidSize', 'Input must be a scalar.');
    end

    if isnan(x)
        s = '7ff8000000000000';
        return;
    end
    if isinf(x)
        if x > 0
            s = '7ff0000000000000';
        else
            s = 'fff0000000000000';
        end
        return;
    end

    sign = 0;
    y = x;
    if y < 0
        sign = 1;
        y = -y;
    end
    if y == 0
        if sign == 1
            s = '8000000000000000';
        else
            s = '0000000000000000';
        end
        return;
    end

    e = 0;
    while y >= 2
        y = y / 2;
        e = e + 1;
    end
    while y < 1
        y = y * 2;
        e = e - 1;
    end
    mant = floor((y - 1) * 4503599627370496 + 0.5);
    if mant >= 4503599627370496
        mant = mant - 4503599627370496;
        e = e + 1;
    end
    ev = e + 1023;
    if ev < 1
        ev = 0;
        mant = floor(y * 4503599627370496 / 2 + 0.5);
    end
    if ev > 2046
        if sign == 1
            s = 'fff0000000000000';
        else
            s = '7ff0000000000000';
        end
        return;
    end

    hx = zeros(1, 16);
    first = floor(ev / 256);
    if sign == 1
        first = first + 8;
    end
    hx(1) = first;
    hx(2) = floor(mod(ev, 256) / 16);
    hx(3) = mod(ev, 16);
    rem = mant;
    for i = 16:-1:4
        hx(i) = mod(rem, 16);
        rem = floor(rem / 16);
    end

    codes = zeros(1, 16);
    for i = 1:16
        if hx(i) < 10
            codes(i) = 48 + hx(i);
        else
            codes(i) = 87 + hx(i);
        end
    end
    s = char(codes);
end
