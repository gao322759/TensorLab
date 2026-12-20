function y = realpow(x, p)
%REALPOW Power function for real bases only.
%   Y = REALPOW(X, P) returns X.^P for real X with real P. If X has any
%   negative element and P is not an integer, REALPOW throws an error.
%
%   Algorithm (clean-room): domain check followed by X.^P. No MathWorks
%   sources were consulted.
%
%   See also POWER (^), NTHROOT, REALLOG, REALSQRT.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'X must be double or single.');
    end
    if ~(strcmp(class(p), 'double') || strcmp(class(p), 'single'))
        error('MATLAB:math:mustBeFloat', 'P must be double or single.');
    end

    nx = numel(x);
    np = numel(p);
    if nx ~= 1 && np ~= 1 && nx ~= np
        error('MATLAB:sizeMismatch', 'X and P must have compatible sizes.');
    end

    if nx == 1 && np > 1
        x = repmat(x, size(p));
    elseif np == 1 && nx > 1
        p = repmat(p, size(x));
    end

    k = 1;
    while k <= numel(x)
        if x(k) < 0 && p(k) ~= floor(p(k))
            error('MATLAB:realpow:negativeBaseNonInteger', ...
                  'Negative base with non-integer exponent is not supported. Use POWER (.^) instead.');
        end
        k = k + 1;
    end

    y = x .^ p;
end
