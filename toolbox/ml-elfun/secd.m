function y = secd(x)
%SECD Secant of angle in degrees.
%   Y = SECD(X) is the secant of X in degrees: SECD(X) = SEC(X*pi/180).
%
%   SECD(X) = 1/COSD(X). The degree reduction, the exact quadrant values and
%   the sign of the zero at the odd multiples of 90 degrees are all provided by
%   the kernel COSD, so no local argument folding is needed here.
%
%   Algorithm (clean-room): reciprocal of the kernel COSD.
%   No MathWorks sources were consulted.
%
%   See also SEC, COSD, CSCD, DEG2RAD.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = 1 ./ cosd(x);
end
