function y = anynan(x)
    if ~(isnumeric(x) || ischar(x) || islogical(x))
        error('MATLAB:math:mustBeNumericCharOrLogical', 'Invalid data type. Argument must be numeric, char, or logical.');
    end
    y = any(isnan(reshape(x, 1, numel(x))));
end
