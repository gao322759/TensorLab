function [x, y, z] = sph2cart(az, el, r)
%SPH2CART Convert spherical coordinates to Cartesian coordinates.
%   [X,Y,Z] = SPH2CART(AZ,EL,R) converts spherical coordinates (azimuth,
%   elevation, radius) to Cartesian coordinates, elementwise with implicit
%   scalar expansion:
%       X = R .* COS(EL) .* COS(AZ)
%       Y = R .* COS(EL) .* SIN(AZ)
%       Z = R .* SIN(EL)
%   (Abramowitz & Stegun 2.5.3 / standard spherical-to-rectangular
%   relations). No MathWorks sources were consulted.
%
%   See also CART2SPH, CART2POL, POL2CART.

    if ~(strcmp(class(az), 'double') || strcmp(class(az), 'single')) || ~(strcmp(class(el), 'double') || strcmp(class(el), 'single')) || ~(strcmp(class(r), 'double') || strcmp(class(r), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    x = r .* cos(el) .* cos(az);
    y = r .* cos(el) .* sin(az);
    z = r .* sin(el);
end
