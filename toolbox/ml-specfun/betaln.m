function y = betaln(x, z)
%BETALN Log of beta function.
%   Y = BETALN(X, Z) = GAMMALN(X) + GAMMALN(Z) - GAMMALN(X+Z).
%
%   Algorithm (clean-room): direct gammaln ratio. No MathWorks sources were
%   consulted.
%
%   See also BETA, GAMMALN.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single')) || ~(strcmp(class(z), 'double') || strcmp(class(z), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = gammaln(x) + gammaln(z) - gammaln(x + z);
end
