function y = bessely(nu, z)
%BESSELY Bessel function of the second kind (Weber function).
%   Y = BESSELY(NU, Z). For integer NU uses the Weber-Schafheitlin integral
%   representation; for non-integer NU uses the reflection formula in terms
%   of BESSELJ.
%
%   Algorithm (clean-room): for integer n,
%   Y_n(x) = (1/pi) * int_0^pi sin(x*sin(t) - n*t) dt
%          - (1/pi) * int_0^inf [e^(n t) + (-1)^n e^(-n t)] e^(-x sinh t) dt,
%   evaluated by composite Simpson rule. Non-integer order via
%   Y_nu = (J_nu cos(nu pi) - J_{-nu}) / sin(nu pi). Identities from public
%   literature (Weber 1878 / Schafheitlin). No MathWorks sources were
%   consulted.
%
%   See also BESSELJ, BESSELH.

    if ~(strcmp(class(nu), 'double') || strcmp(class(nu), 'single')) || ~(strcmp(class(z), 'double') || strcmp(class(z), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    if ~isscalar(z)
        yv = zeros(1, numel(z) + 1);
        for i = 1:numel(z)
            yv(1, i) = bessely(nu, z(i));
        end
        y = yv(1, 1:numel(z));
        if size(z, 1) > size(z, 2)
            y = y.';
        end
        return;
    end

    if z <= 0
        y = -Inf;
        return;
    end

    if nu == floor(nu) && abs(nu) <= 50
        n = abs(nu);

        % Integral 1: (1/pi) * int_0^pi sin(z*sin(t) - n*t) dt, Simpson
        N = 2000;
        h = pi / N;
        s1 = sin(z * sin(0)) - n * 0;
        j = 1;
        while j < N
            tj = j * h;
            f = sin(z * sin(tj) - n * tj);
            if mod(j, 2) == 1
                s1 = s1 + 4 * f;
            else
                s1 = s1 + 2 * f;
            end
            j = j + 1;
        end
        s1 = s1 + sin(z * sin(pi) - n * pi);
        I1 = h / 3 * s1;

        % Integral 2: (1/pi) * int_0^T [e^(n t) + (-1)^n e^(-n t)] e^(-z sinh t) dt
        % truncation: z*sinh(T) >= 45
        T = asinh(45 / z);
        N2 = 1000;
        h2 = T / N2;
        sgn = 1;
        if mod(n, 2) == 1
            sgn = -1;
        end
        s2 = (exp(0) + sgn * exp(0)) * exp(-z * sinh(0));
        j = 1;
        while j < N2
            tj = j * h2;
            f = (exp(n * tj) + sgn * exp(-n * tj)) * exp(-z * sinh(tj));
            if mod(j, 2) == 1
                s2 = s2 + 4 * f;
            else
                s2 = s2 + 2 * f;
            end
            j = j + 1;
        end
        fT = (exp(n * T) + sgn * exp(-n * T)) * exp(-z * sinh(T));
        s2 = s2 + fT;
        I2 = h2 / 3 * s2;

        y = (I1 - I2) / pi;
        if nu < 0
            y = (-1)^n * y;
        end
    else
        if abs(sin(nu * pi)) < 1e-14
            y = NaN;
        else
            y = (besselj(nu, z) * cos(nu * pi) - besselj(-nu, z)) / sin(nu * pi);
        end
    end
end
