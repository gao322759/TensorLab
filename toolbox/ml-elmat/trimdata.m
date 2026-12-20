function y = trimdata(x, n)
%TRIMDATA Trim data to a maximum size along the first dimension.
%   Y = TRIMDATA(X, N) returns X trimmed to at most N rows (at most N
%   columns when X is a row vector), keeping the leading elements. X is
%   returned unchanged when it is already within the target size; padding
%   is never performed.
%
%   Algorithm (clean-room): definition from the public MATLAB
%   documentation of TRIMDATA semantics. No MathWorks sources were
%   consulted.
%
%   Note: the options ('Like', 'TrimSide') are a documented gap (the
%   kernel cannot dispatch on trailing name-value arguments).
%
%   See also RESIZE, PADDATA.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(isnumeric(n) && isscalar(n) && isreal(n)) || n < 0 || n ~= floor(n)
        error('MATLAB:resize:InvalidLength', 'Size arguments must be real integers.');
    end

    if size(x, 1) == 1
        if size(x, 2) > n
            y = x(1, 1:n);
        else
            y = x;
        end
    else
        if size(x, 1) > n
            y = x(1:n, 1:size(x, 2));
        else
            y = x;
        end
    end
end
