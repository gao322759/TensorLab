function s = setstr(x)
%SETSTR Convert numeric codes to a character array (legacy).
%   S = SETSTR(X) converts the numeric array X to characters.
%
%   Clean-room implementation (same as CHAR for numeric input).

    s = char(x);
end
