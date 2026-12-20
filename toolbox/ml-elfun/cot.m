function y = cot(x)
%COT Cotangent.
%   Y = COT(X) is the cotangent of X, elementwise: COT(X) = 1/TAN(X).
%
%   Algorithm (clean-room): COS(X)./SIN(X). Definition per Abramowitz &
%   Stegun 4.3.1. No MathWorks sources were consulted.
%
%   See also TAN, COTD, COTH, SEC, CSC.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = cos(x) ./ sin(x);
end
