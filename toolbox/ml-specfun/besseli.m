function y = besseli(nu, z)
%BESSELI Modified Bessel function of the first kind.
%   Y = BESSELI(NU, Z) = I_nu(z) = (z/2)^nu sum (z/2)^{2m} / (m! Gamma(nu+m+1)).
%
%   Algorithm (clean-room): Taylor series. No MathWorks sources were consulted.

    if ~(strcmp(class(nu), 'double') || strcmp(class(nu), 'single')) || ~(strcmp(class(z), 'double') || strcmp(class(z), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    yv = zeros(1, numel(z) + 1);
    for k = 1:numel(z)
        if abs(z(k)) < 30
            m = 0;
            term = 1;
            sum = 0;
            while m < 100
                sum = sum + term;
                m = m + 1;
                term = term * (z(k)/2)^2 / (m * (nu + m));
                if abs(term) < 1e-16 * abs(sum)
                    m = 100;
                end
            end
            yv(1, k) = (z(k) / 2) ^ nu .* sum ./ gamma(nu + 1);
        else
            yv(1, k) = exp(z(k)) / sqrt(2 * pi * abs(z(k)));
        end
    end
    y = yv(1, 1:numel(z));
    if numel(z) > 1 && size(z, 1) > size(z, 2)
        y = y.';
    end
end
