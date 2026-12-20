function y = csc(x)
%CSC Cosecant.
%   Y = CSC(X) is the cosecant of X, elementwise: CSC(X) = 1/SIN(X).
%   Real X in radians; CSC(0) = Inf, CSC(pi) = Inf.
%
%   Algorithm (clean-room): direct reciprocal of SIN. Definition per
%   Abramowitz & Stegun 4.3.1. No MathWorks sources were consulted.
%
%   See also SIN, CSCD, CSCH, SEC, COT.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = 1 ./ sin(x);
end
