function y = betainc(x, a, b)
%BETAINC Regularized incomplete beta function.
%   Y = BETAINC(X, A, B) = I_X(A, B) computes the regularized incomplete
%   beta function for each element of X.
%
%   Algorithm (clean-room): Numerical Recipes-style Lentz continued
%   fraction for the incomplete beta ratio with the standard symmetry
%   relation I_x(a,b) = 1 - I_{1-x}(b,a). Public textbook identities
%   (Numerical Recipes / Abramowitz & Stegun 26.5). No MathWorks sources
%   were consulted.
%
%   See also BETAINCINV, BETA.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single')) || ~(strcmp(class(a), 'double') || strcmp(class(a), 'single')) || ~(strcmp(class(b), 'double') || strcmp(class(b), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if min(min(a)) < 0 || min(min(b)) < 0
        error('MATLAB:betainc:PositiveW', 'A and B must be nonnegative.');
    end

    nx = numel(x);
    na = numel(a);
    nb = numel(b);

    yv = zeros(1, nx + 1);
    for k = 1:nx
        xk = x(k);
        if na > 1
            ak = a(k);
        else
            ak = a(1);
        end
        if nb > 1
            bk = b(k);
        else
            bk = b(1);
        end

        if xk <= 0
            yv(1, k) = 0;
        elseif xk >= 1
            yv(1, k) = 1;
        elseif xk > (ak + 1) / (ak + bk + 2)
            % Symmetry: compute the cheaper side.
            yv(1, k) = 1 - betainc(1 - xk, bk, ak);
        else
            lbeta = gammaln(ak) + gammaln(bk) - gammaln(ak + bk);

            % Lentz continued fraction (two half-steps per iteration).
            tiny = 1e-300;
            qab = ak + bk;
            qap = ak + 1;
            qam = ak - 1;
            c = 1;
            d = 1 - qab * xk / qap;
            if abs(d) < tiny
                d = tiny;
            end
            d = 1 / d;
            h = d;
            converged = 0;
            m = 1;
            while m <= 500 && ~converged
                m2 = 2 * m;
                aa = m * (bk - m) * xk / ((qam + m2) * (ak + m2));
                d = 1 + aa * d;
                if abs(d) < tiny
                    d = tiny;
                end
                c = 1 + aa / c;
                if abs(c) < tiny
                    c = tiny;
                end
                d = 1 / d;
                delt = d * c;
                h = h * delt;
                if abs(delt - 1) < 1e-15
                    converged = 1;
                end
                if ~converged
                    aa = -(ak + m) * (qab + m) * xk / ((ak + m2) * (ak + m2 + 1));
                    d = 1 + aa * d;
                    if abs(d) < tiny
                        d = tiny;
                    end
                    c = 1 + aa / c;
                    if abs(c) < tiny
                        c = tiny;
                    end
                    d = 1 / d;
                    delt = d * c;
                    h = h * delt;
                    if abs(delt - 1) < 1e-15
                        converged = 1;
                    end
                end
                m = m + 1;
            end

            yv(1, k) = exp(-lbeta + ak * log(xk) + bk * log(1 - xk)) / ak * h;
        end
    end

    y = yv(1, 1:nx);
    if nx > 1 && size(x, 1) > size(x, 2)
        y = y.';
    end
end
