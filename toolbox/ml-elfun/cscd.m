function y = cscd(x)
%CSCD Cosecant of angle in degrees.
%   Y = CSCD(X) is the cosecant of X, where X is in degrees, elementwise:
%   CSCD(X) = 1/SIND(X). CSCD(0) = Inf, CSCD(180) = Inf, CSCD(-180) = -Inf.
%
%   SIND does the degree reduction, returns the exact quadrant values and
%   preserves the sign of the zero at the multiples of 180 degrees
%   (SIND(-180) = -0, SIND(+180) = +0), so the poles of CSCD come out as +Inf or
%   -Inf with the sign MATLAB returns, without any local pole handling.
%
%   Algorithm (clean-room): reciprocal of the kernel SIND.
%   No MathWorks sources were consulted.
%
%   See also CSC, SIND, SECD, COTD, DEG2RAD.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = 1 ./ sind(x);
end
