function y = beta(x, z)
%BETA Beta function.
%   Y = BETA(X, Z) = GAMMA(X)*GAMMA(Z)/GAMMA(X+Z).
%
%   Algorithm (clean-room): direct gamma ratio. No MathWorks sources were
%   consulted.
%
%   See also BETALN, GAMMA, BESSELI.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single')) || ~(strcmp(class(z), 'double') || strcmp(class(z), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = gamma(x) .* gamma(z) ./ gamma(x + z);
end
