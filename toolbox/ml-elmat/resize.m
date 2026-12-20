function y = resize(x, n)
%RESIZE Resize data along the first dimension, padding or trimming.
%   Y = RESIZE(X, N) returns X resized to N rows (N columns when X is a
%   row vector): missing elements are appended as zeros and surplus
%   trailing elements are removed. X is returned unchanged when it already
%   has the requested size.
%
%   Algorithm (clean-room): definition from the public MATLAB
%   documentation of RESIZE semantics (zero padding combined with
%   trailing trimming). No MathWorks sources were consulted.
%
%   Note: the options ('Like', 'Pattern') and multi-dimension size
%   vectors are a documented gap (the kernel cannot dispatch on trailing
%   name-value arguments).
%
%   See also PADDATA, TRIMDATA.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(isnumeric(n) && isscalar(n) && isreal(n)) || n < 0 || n ~= floor(n)
        error('MATLAB:resize:InvalidLength', 'Size arguments must be real integers.');
    end

    if size(x, 1) == 1
        m = size(x, 2);
        if n > m
            y = [x, zeros(1, n - m)];
        elseif n < m
            y = x(1, 1:n);
        else
            y = x;
        end
    else
        m = size(x, 1);
        if n > m
            y = [x; zeros(n - m, size(x, 2))];
        elseif n < m
            y = x(1:n, 1:size(x, 2));
        else
            y = x;
        end
    end
end
