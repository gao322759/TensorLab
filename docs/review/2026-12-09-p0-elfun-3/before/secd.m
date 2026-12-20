function y = secd(x)
%SECD Secant of angle in degrees.
%   Y = SECD(X) is the secant of X in degrees: SECD(X) = SEC(X*pi/180).
%
%   Algorithm (clean-room): COS(X*pi/180) -> reciprocal. No MathWorks
%   sources were consulted.
%
%   See also SEC, COSD, CSCD, DEG2RAD.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = 1 ./ cosd(x);
end
