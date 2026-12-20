function h = besselh(nu, k, z)
%BESSELH Hankel functions (Bessel functions of the third kind).
%   H = BESSELH(NU, K, Z). K=1 gives H^{(1)}, K=2 gives H^{(2)}.
%   H^{(1)} = J + i*Y, H^{(2)} = J - i*Y.
%
%   Algorithm (clean-room): composition of J and Y. No MathWorks sources
%   were consulted.

    if ~(strcmp(class(nu), 'double') || strcmp(class(nu), 'single')) || ~(strcmp(class(z), 'double') || strcmp(class(z), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    j = besselj(nu, z);
    yy = bessely(nu, z);
    if k == 1
        h = j + 1i * yy;
    else
        h = j - 1i * yy;
    end
end
