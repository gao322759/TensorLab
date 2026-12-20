function y = cotd(x)
%COTD Cotangent of angle in degrees.
%   Y = COTD(X) is the cotangent of X, where X is in degrees, elementwise:
%   COTD(X) = COSD(X)/SIND(X). COTD(0) = Inf, COTD(180) = -Inf,
%   COTD(-180) = Inf, COTD(-0) = -Inf.
%
%   SIND carries the degree reduction, the exact quadrant values and the sign of
%   the zero at the multiples of 180 degrees, and COSD returns +0 at the odd
%   multiples of 90 degrees. The poles therefore follow from the division
%   itself, with no local folding and no pole assembly:
%   COTD(270) = +0 / -1 = -0 and COTD(-270) = +0 / +1 = +0, as in MATLAB.
%
%   Algorithm (clean-room): COSD divided by SIND, both evaluated by the kernel.
%   No MathWorks sources were consulted.
%
%   See also COT, TAND, SIND, COSD, DEG2RAD.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = cosd(x) ./ sind(x);
end
