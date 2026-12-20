function r = getrangefromclass(x)
%GETRANGEFROMCLASS Default display range for an image class.
c = class(x);
r = [0 1];
if strcmp(c, 'uint8')
    r = [0 255];
elseif strcmp(c, 'int8')
    r = [-128 127];
elseif strcmp(c, 'uint16')
    r = [0 65535];
elseif strcmp(c, 'int16')
    r = [-32768 32767];
elseif strcmp(c, 'uint32')
    r = [0 4294967295];
elseif strcmp(c, 'int32')
    r = [-2147483648 2147483647];
elseif ~(strcmp(c, 'double') || strcmp(c, 'single') || strcmp(c, 'logical'))
    error('getrangefromclass:unsupportedClass', ...
        'getrangefromclass: input must be numeric or logical');
end
end
