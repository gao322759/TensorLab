function y = coth(x)
%COTH Hyperbolic cotangent.
%   Y = COTH(X) = COSH(X)/SINH(X) = 1/TANH(X).
%
%   Algorithm (clean-room): COSH(X)./SINH(X). Definition per Abramowitz &
%   Stegun 4.5.3. No MathWorks sources were consulted.
%
%   See also TANH, SECH, CSCH, COT.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = cosh(x) ./ sinh(x);
end
