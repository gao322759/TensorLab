function s = superiorfloat(a, b)
%SUPERIORFLOAT Class of the floating-point type an operation would produce.
%   S = SUPERIORFLOAT(A,B) returns 'single' when either operand is single,
%   otherwise 'double'.  Both operands must be single or double.
%
%   Clean-room implementation.  Documented gap: the single-argument form is
%   provided through a default empty second argument.

    arguments
        a
        b = []
    end
    twoarg = ~isempty(b);
    ca = class(a);
    fa = false;
    if strcmp(ca, 'double')
        fa = true;
    elseif strcmp(ca, 'single')
        fa = true;
    elseif strcmp(ca, 'char')
        fa = true;
    end
    if ~fa
        error('MATLAB:superiorfloat:invalidType', 'Inputs must be single or double.');
    end
    hass = strcmp(ca, 'single');
    if twoarg
        cb = class(b);
        fb = false;
        if strcmp(cb, 'double')
            fb = true;
        elseif strcmp(cb, 'single')
            fb = true;
        elseif strcmp(cb, 'char')
            fb = true;
        end
        if ~fb
            error('MATLAB:superiorfloat:invalidType', 'Inputs must be single or double.');
        end
        if strcmp(cb, 'single')
            hass = true;
        end
    end
    if hass
        s = 'single';
    else
        s = 'double';
    end
end
