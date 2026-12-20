function y = sech(x)
%SECH Hyperbolic secant.
%   Y = SECH(X) = 1/COSH(X). SECH(0) = 1.
%
%   Algorithm (clean-room): direct reciprocal of COSH. Definition per
%   Abramowitz & Stegun 4.5.3. No MathWorks sources were consulted.
%
%   See also COSH, SECH, ASECH, CSC.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = 1 ./ cosh(x);
end
