function y = nthroot(x, n)
%NTHROOT Real nth root of real numbers.
%   Y = NTHROOT(X, N) returns the real nth root of X with respect to N.
%   If X is negative and N is an odd integer, Y is negative.
%   If X is negative and N is an even integer, NTHROOT raises an error.
%
%   Algorithm (clean-room): sign-preserving root via |X|^(1/N) with sign
%   handling for negative odd roots. No MathWorks sources were consulted.
%
%   See also POWER, POW2, REALPOW.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:nthroot:mustBeFloat', 'X must be double or single.');
    end
    if ~(strcmp(class(n), 'double') || strcmp(class(n), 'single'))
        error('MATLAB:nthroot:mustBeFloat', 'N must be double or single.');
    end

    if isscalar(n)
        if n < 0 || n ~= floor(n) || ~isfinite(n)
            error('MATLAB:nthroot:mustBePositiveInteger', 'N must be a positive integer.');
        end
    end

    nx = numel(x);
    nn = numel(n);
    if nx ~= 1 && nn ~= 1 && nx ~= nn
        error('MATLAB:nthroot:sizeMismatch', 'X and N must have compatible sizes.');
    end

    if nx == 1 && nn > 1
        x = repmat(x, size(n));
    elseif nn == 1 && nx > 1
        n = repmat(n, size(x));
    end

    yv = zeros(1, numel(x) + 1);
    k = 1;
    while k <= numel(x)
        xk = x(k);
        nk = n(k);
        if xk == 0
            yv(1, k) = 0;
        elseif xk > 0
            yv(1, k) = xk ^ (1/nk);
        else
            if nk ~= floor(nk)
                yv(1, k) = NaN;
            elseif mod(nk, 2) == 0
                error('MATLAB:nthroot:NegXNotOddIntegerN', 'X must be nonnegative when N is an even integer.');
            else
                yv(1, k) = -(abs(xk) ^ (1/nk));
            end
        end
        k = k + 1;
    end
    y = yv(1, 1:numel(x));
    if numel(x) > 1 && size(x, 1) > size(x, 2)
        y = y.';
    end
end
