function y = atand(x)
%ATAND Inverse tangent in degrees.
%   Y = ATAND(X) is the inverse tangent (arctangent) of X in degrees.
%   For real X, ATAND(X) is in the interval [-90, 90].
%
%   Algorithm (clean-room): ATAN(X)*180/PI. Definition per Abramowitz &
%   Stegun 4.4.26 with degree scaling. No MathWorks sources were consulted.
%
%   See also ATAN, ATAN2D, TAND, DEG2RAD.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = atan(x) .* (180 / pi);
end
