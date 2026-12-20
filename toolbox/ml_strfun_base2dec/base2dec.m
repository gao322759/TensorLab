function v = base2dec(s, base)
%BASE2DEC Convert base-B string to decimal number.
%   V = BASE2DEC(S,BASE) converts the base-B digit string S to a double.
%
%   Clean-room implementation of the positional numeral system (0-9, A-Z
%   digits).  Documented gap: embedded spaces are skipped, but no other
%   MATLAB-specific formatting options are supported.

    if ~strcmp(class(s), 'char')
        error('MATLAB:base2dec:invalidInput', 'Input must be a character vector.');
    end
    if base < 2 || base > 36
        error('MATLAB:base2dec:invalidBase', 'Base must be between 2 and 36.');
    end
    d = double(s);
    n = numel(d);
    v = 0;
    for i = 1:n
        c = d(i);
        dv = -1;
        if c == 32
            dv = -1;
        elseif c >= 48 && c <= 57
            dv = c - 48;
        elseif c >= 65 && c <= 90
            dv = c - 55;
        elseif c >= 97 && c <= 122
            dv = c - 87;
        else
            error('MATLAB:base2dec:invalidDigit', 'Input contains an invalid digit.');
        end
        if dv >= 0
            if dv >= base
                error('MATLAB:base2dec:invalidDigit', 'Digit is out of range for the base.');
            end
            v = v * base + dv;
        end
    end
end
