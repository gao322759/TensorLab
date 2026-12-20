function z = atan2d(y, x)
%ATAN2D Four-quadrant inverse tangent in degrees.
%   Z = ATAN2D(Y,X) returns the four-quadrant inverse tangent of Y and X in
%   degrees, elementwise: ATAN2D(0,0) = 0, ATAN2D(1,0) = 90, ATAN2D(0,-1) = 180
%   and ATAN2D(-1,0) = -90. Both arguments must be real, double or single.
%
%   Algorithm (clean-room): Z = (180/pi)*ATAN2(Y,X), the degree conversion of the
%   four-quadrant arctangent. Definition and quadrant convention per Abramowitz &
%   Stegun 4.4.2 and NIST DLMF 4.23.22-4.23.23; ATAN2 accuracy target per Cody &
%   Waite (1980). No MathWorks sources were consulted.
%
%   See also ATAN2, ATAND, ACOTD, ANGLE.

    cly = class(y);
    clx = class(x);
    ok = (strcmp(cly, 'double') || strcmp(cly, 'single')) && ...
         (strcmp(clx, 'double') || strcmp(clx, 'single'));
    if ~ok
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Arguments must be double or single.');
    end
    z = atan2(y, x) * (180 / pi);
end
