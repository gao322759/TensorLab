function tf = isinteger(x)
%ISINTEGER True for integer arrays.
%   TF = ISINTEGER(X) returns logical true when X is of an integer class
%   (int8/int16/int32/int64 or uint8/uint16/uint32/uint64).
%
%   Clean-room implementation.

    c = class(x);
    tf = false;
    if strcmp(c, 'int8')
        tf = true;
    elseif strcmp(c, 'int16')
        tf = true;
    elseif strcmp(c, 'int32')
        tf = true;
    elseif strcmp(c, 'int64')
        tf = true;
    elseif strcmp(c, 'uint8')
        tf = true;
    elseif strcmp(c, 'uint16')
        tf = true;
    elseif strcmp(c, 'uint32')
        tf = true;
    elseif strcmp(c, 'uint64')
        tf = true;
    end
end
