function y = csch(x)
%CSCH Hyperbolic cosecant.
%   Y = CSCH(X) is the hyperbolic cosecant of X, elementwise:
%   CSCH(X) = 1/SINH(X). CSCH(0) = Inf.
%   For large |X|, |CSCH(X)| approaches 0 exponentially.
%
%   Algorithm (clean-room): direct reciprocal of SINH. Definition per
%   Abramowitz & Stegun 4.5.3. No MathWorks sources were consulted.
%
%   See also SINH, SECH, COTH, CSC.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = 1 ./ sinh(x);
end
