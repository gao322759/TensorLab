function y = airy(k, x)
%AIRY Airy functions and their derivatives.
%   Y = AIRY(K, X): K=0 gives Ai, K=1 gives Ai', K=2 gives Bi, K=3 gives Bi'.
%
%   Algorithm (clean-room): Maclaurin series for f(x), g(x) with
%   Ai = a1*f - a2*g, Bi = sqrt(3)*(a1*f + a2*g), where
%   f(x) = sum 3^m x^(3m) * Gamma(m+1/3) / (Gamma(1/3) Gamma(3m+1)),
%   g(x) = sum 3^m x^(3m+1) * Gamma(m+2/3) / (Gamma(2/3) Gamma(3m+2)).
%   Terms evaluated in log domain to avoid overflow; per Abramowitz &
%   Stegun 10.4.x (public mathematical identities). No MathWorks sources
%   were consulted.
%
%   See also BESSELJ, GAMMA.

    if ~(isnumeric(k) && isscalar(k) && isreal(k) && k == floor(k) && k >= 0 && k <= 3)
        error('MATLAB:airy:InvalidOrder', 'K must be an integer from 0 through 3.');
    end
    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    a1 = 3 ^ (-2/3) / gamma(2/3);
    a2 = 3 ^ (-1/3) / gamma(1/3);
    lg1 = gammaln(1/3);
    lg2 = gammaln(2/3);

    yv = zeros(1, numel(x) + 1);
    for i = 1:numel(x)
        xi = x(i);
        ai = abs(xi);
        M = 40 + ceil(2.9 * ai);

        f = 1;
        g = xi;
        fp = 0;
        gp = 1;

        m = 1;
        while m <= M
            % f term: 3^m * xi^(3m) * Gamma(m+1/3) / (Gamma(1/3) * Gamma(3m+1))
            lf = m * (3 * log(ai) + log(3)) + gammaln(m + 1/3) - lg1 - gammaln(3*m + 1);
            if xi < 0 && mod(m, 2) == 1
                f = f - exp(lf);
            else
                f = f + exp(lf);
            end
            % g term: 3^m * xi^(3m+1) * Gamma(m+2/3) / (Gamma(2/3) * Gamma(3m+2))
            lg = m * (3 * log(ai) + log(3)) + log(ai) + gammaln(m + 2/3) - lg2 - gammaln(3*m + 2);
            if xi < 0 && mod(m, 2) == 0
                g = g - exp(lg);
            else
                g = g + exp(lg);
            end
            % fp term (m >= 1): 3^m * xi^(3m-1) * Gamma(m+1/3) / (Gamma(1/3) * Gamma(3m))
            lfp = m * (3 * log(ai) + log(3)) + gammaln(m + 1/3) - lg1 - gammaln(3*m) - log(ai);
            if lfp > -700
                tfp = exp(lfp);
                if mod(m, 2) == 0
                    % xi^(3m-1): 3m-1 odd when m even -> sign follows xi
                    if xi < 0
                        fp = fp - tfp;
                    else
                        fp = fp + tfp;
                    end
                else
                    fp = fp + tfp;
                end
            end
            % gp term: 3^m * xi^(3m) * Gamma(m+2/3) / (Gamma(2/3) * Gamma(3m+1))
            lgp = m * (3 * log(ai) + log(3)) + gammaln(m + 2/3) - lg2 - gammaln(3*m + 1);
            if xi < 0 && mod(m, 2) == 1
                gp = gp - exp(lgp);
            else
                gp = gp + exp(lgp);
            end

            m = m + 1;
        end
        if xi == 0
            fp = 0;
        end

        if k == 0
            yv(1, i) = a1 * f - a2 * g;
        elseif k == 1
            yv(1, i) = a1 * fp - a2 * gp;
        elseif k == 2
            yv(1, i) = sqrt(3) * (a1 * f + a2 * g);
        else
            yv(1, i) = sqrt(3) * (a1 * fp + a2 * gp);
        end
    end

    y = yv(1, 1:numel(x));
    if numel(x) > 1 && size(x, 1) > size(x, 2)
        y = y.';
    end
end
