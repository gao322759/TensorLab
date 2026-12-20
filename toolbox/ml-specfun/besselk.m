function y = besselk(nu, z)
%BESSELK Modified Bessel function of the second kind.
%   Y = BESSELK(NU, Z). For non-integer NU uses the reflection formula
%   K_nu = pi/2 * (I_{-nu} - I_nu) / sin(nu*pi); for integer NU that formula
%   is 0/0, so the t-domain integral representation is used instead:
%   K_n(z) = int_0^inf e^{-z*cosh(t)} cosh(n*t) dt
%   (substitution u = z*sinh(t) in the classical K_n integral), evaluated
%   by composite Simpson rule. The integrand is smooth for every z > 0
%   (no 1/z spike at the origin), which keeps small-z accurate.
%
%   Algorithm (clean-room): relations to besseli and the standard integral
%   representation from public literature. No MathWorks sources were
%   consulted.
%
%   See also BESSELI, BESSELJ.

    if ~(strcmp(class(nu), 'double') || strcmp(class(nu), 'single')) || ~(strcmp(class(z), 'double') || strcmp(class(z), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    if ~isscalar(z)
        yv = zeros(1, numel(z) + 1);
        for i = 1:numel(z)
            yv(1, i) = besselk(nu, z(i));
        end
        y = yv(1, 1:numel(z));
        if size(z, 1) > size(z, 2)
            y = y.';
        end
        return;
    end

    if z <= 0
        y = Inf;
        return;
    end

    if nu == floor(nu)
        n = abs(nu);

        % Upper limit T where the exponent
        %   phi(t) = n*t - z*cosh(t)
        % has decayed below -90. phi is unimodal (rises like n*t for small
        % t, then z*cosh(t) dominates), so a simple forward scan finds the
        % tail crossing.
        T = 1;
        phi = n * T - z * cosh(T);
        cnt = 0;
        while phi > -90 && cnt < 200
            T = T + 1;
            phi = n * T - z * cosh(T);
            cnt = cnt + 1;
        end

        % Composite Simpson on a uniform t grid (vectorized): points
        % 0..T, weights 1 4 2 ... 4 1. exp underflows to 0 past the tail.
        N = 20000;
        h = T / N;
        t = h * (0:N);
        e = -z * cosh(t);
        f = (exp(n * t + e) + exp(-n * t + e)) / 2;
        w = ones(1, N + 1);
        w(2:2:N) = 4;
        w(3:2:N) = 2;
        y = h / 3 * sum(w .* f);
    else
        if abs(sin(nu * pi)) < 1e-14
            y = NaN;
        else
            y = pi / 2 * (besseli(-nu, z) - besseli(nu, z)) / sin(nu * pi);
        end
    end
end
