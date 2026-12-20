function [theta, rho] = cart2pol(x, y)
%CART2POL Transform Cartesian to polar coordinates.
%   [THETA, RHO] = CART2POL(X, Y) transforms the two-dimensional Cartesian
%   coordinates to polar. THETA = ATAN2(Y, X), RHO = SQRT(X^2 + Y^2).
%
%   Algorithm (clean-room): standard transformation. No MathWorks sources
%   were consulted.
%
%   See also POL2CART, CART2SPH.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single')) || ~(strcmp(class(y), 'double') || strcmp(class(y), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    theta = atan2(y, x);
    rho = sqrt(x .^ 2 + y .^ 2);
end
