function y = paddata(x, n)
%PADDATA Pad array to a minimum size along the first dimension.
%   Y = PADDATA(X, N) pads X with zeros so that it has at least N rows
%   (at least N columns when X is a row vector). Existing elements are
%   never removed: if X already meets the target the result equals X.
%   Extra elements are never truncated.
%
%   Algorithm (clean-room): definition from the public MATLAB
%   documentation of PADDATA semantics. No MathWorks sources were
%   consulted.
%
%   See also RESIZE.

    if ~(isnumeric(n) && isscalar(n) && isreal(n)) || n < 0 || n ~= floor(n)
        error('MATLAB:resize:InvalidLength', ...
            'Size arguments must be real integers.');
    end

    if n == 0
        y = x;
        return;
    end

    if size(x, 1) == 1
        % Row vector: pad columns; unchanged when already long enough.
        if size(x, 2) < n
            y = [x, zeros(1, n - size(x, 2), 'like', x)];
        else
            y = x;
        end
    elseif size(x, 1) < n
        % General array: pad rows.
        y = [x; zeros(n - size(x, 1), size(x, 2), 'like', x)];
    else
        y = x;
    end
end
