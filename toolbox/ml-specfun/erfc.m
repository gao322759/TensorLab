function y = erfc(x)
%ERFC Complementary error function.
%   Y = ERFC(X) = 1 - ERF(X).
%
%   Algorithm (clean-room): direct complement. No MathWorks sources were
%   consulted.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = 1 - erf(x);
end
