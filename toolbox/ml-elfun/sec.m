function y = sec(x)
%SEC Secant.
%   Y = SEC(X) is the secant of X, elementwise: SEC(X) = 1/COS(X).
%   Real X in radians; SEC(pi/2) = Inf, SEC(0) = 1.
%
%   Algorithm (clean-room): direct reciprocal of COS. Definition per
%   Abramowitz & Stegun 4.3.1. No MathWorks sources were consulted.
%
%   See also COS, SECD, SECH, CSC, COT.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = 1 ./ cos(x);
end
