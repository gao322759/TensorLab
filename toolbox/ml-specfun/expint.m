function y = expint(x)
%EXPINT Exponential integral E1.
%   Y = EXPINT(X) = INT_X^INF EXP(-T)/T DT = E1(X), evaluated elementwise
%   for real X > 0. EXPINT(0) = Inf.
%
%   Algorithm (clean-room): for X <= 1 the convergent series
%       E1(X) = -GAMMA_E - LOG(X) + SUM_{k>=1} (-1)^{k+1} X^k/(k k!)
%   (Abramowitz & Stegun 5.1.11) and for X > 1 the Legendre continued
%   fraction for E1(X)*EXP(X) evaluated with the modified Lentz algorithm
%   (A&S 5.1.22, Numerical Recipes ch.6). Euler's constant is taken to 17
%   significant digits. No MathWorks sources were consulted.
%
%   Note: only real X >= 0 is supported; negative X (complex E1 in MATLAB)
%   is a documented gap.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if min(min(real(x))) < 0
        error('MATLAB:expint:NegativeInput', 'Negative input is not supported.');
    end

    gam = 0.5772156649015329;
    nx = numel(x);
    yv = zeros(1, nx + 1);
    for k = 1:nx
        xk = real(x(k));
        if xk == 0
            yv(1, k) = Inf;
        elseif xk <= 1
            % series: E1(X) = -gamma - log(X) + SUM (-1)^(k+1) X^k/(k k!)
            term = xk;
            ssum = -gam - log(xk) + xk;
            n = 1;
            conv = 0;
            while n < 200 && ~conv
                n = n + 1;
                term = -term * xk / n;
                add = term / n;
                ssum = ssum + add;
                if abs(add) < abs(ssum) * 1e-17
                    conv = 1;
                end
            end
            yv(1, k) = ssum;
        else
            % Legendre continued fraction for E1(X)*EXP(X)
            tiny = 1e-300;
            bcf = xk + 1;
            ccf = 1 / tiny;
            dcf = 1 / bcf;
            h = dcf;
            i = 0;
            conv = 0;
            while i < 500 && ~conv
                i = i + 1;
                an = -i * i;
                bcf = bcf + 2;
                dcf = an * dcf + bcf;
                if abs(dcf) < tiny
                    dcf = tiny;
                end
                ccf = bcf + an / ccf;
                if abs(ccf) < tiny
                    ccf = tiny;
                end
                dcf = 1 / dcf;
                del = dcf * ccf;
                h = h * del;
                if abs(del - 1) < 1e-17
                    conv = 1;
                end
            end
            yv(1, k) = h * exp(-xk);
        end
    end

    y = yv(1, 1:nx);
    if nx > 1 && size(x, 1) > size(x, 2)
        y = y.';
    end
end
