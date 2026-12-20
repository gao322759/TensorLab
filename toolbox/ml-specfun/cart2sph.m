function [theta, phi, r] = cart2sph(x, y, z)
%CART2SPH Transform Cartesian to spherical coordinates.
%   [THETA, PHI, R] = CART2SPH(X, Y, Z). THETA = ATAN2(Y, X),
%   PHI = ATAN2(Z, SQRT(X^2+Y^2)), R = SQRT(X^2+Y^2+Z^2).
%
%   Algorithm (clean-room): standard transformation. No MathWorks sources
%   were consulted.
%
%   See also SPH2CART, CART2POL.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single')) || ~(strcmp(class(y), 'double') || strcmp(class(y), 'single')) || ~(strcmp(class(z), 'double') || strcmp(class(z), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    theta = atan2(y, x);
    phi = atan2(z, sqrt(x .^ 2 + y .^ 2));
    r = sqrt(x .^ 2 + y .^ 2 + z .^ 2);
end
