function y = cast(x, cls)
%CAST Convert a value to another class.
%   Y = CAST(X,CLS) converts X to the class named by the character vector CLS.
%   Supported classes: double, single, (u)int8/16/32/64, logical, char.
%
%   Clean-room implementation.  Documented gap: the 'like' option
%   (CAST(X,'like',Y)) is not supported.

    y = [];
    if strcmpi(cls, 'double')
        y = double(x);
    elseif strcmpi(cls, 'single')
        y = single(x);
    elseif strcmpi(cls, 'int8')
        y = int8(x);
    elseif strcmpi(cls, 'int16')
        y = int16(x);
    elseif strcmpi(cls, 'int32')
        y = int32(x);
    elseif strcmpi(cls, 'int64')
        y = int64(x);
    elseif strcmpi(cls, 'uint8')
        y = uint8(x);
    elseif strcmpi(cls, 'uint16')
        y = uint16(x);
    elseif strcmpi(cls, 'uint32')
        y = uint32(x);
    elseif strcmpi(cls, 'uint64')
        y = uint64(x);
    elseif strcmpi(cls, 'logical')
        y = logical(x);
    elseif strcmpi(cls, 'char')
        y = char(x);
    else
        error('MATLAB:cast:invalidType', 'Unsupported class name.');
    end
end
