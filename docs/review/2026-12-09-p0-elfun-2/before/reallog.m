function y = reallog(x)
%REALLOG Natural logarithm for nonnegative real arguments only.
%   Y = REALLOG(X) returns log(X) for real X > 0. If X has any negative or
%   complex element, REALLOG throws an error. REALLOG(0) = -Inf.
%
%   Algorithm (clean-room): type and domain check followed by LOG. Domain
%   convention matches MATLAB: inputs must be pure real. No MathWorks sources
%   were consulted.
%
%   See also LOG, LOG10, LOG2, REALPOW, REALSQRT.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~isreal(x)
        error('MATLAB:reallog:complexInput', 'Input must be real. Use LOG for complex inputs.');
    end
    if isscalar(x)
        neg = x < 0;
    else
        neg = any(x(:) < 0);
    end
    if neg
        error('MATLAB:reallog:negativeInput', 'Input must be nonnegative. Use LOG for negative inputs.');
    end
    y = log(x);
end
