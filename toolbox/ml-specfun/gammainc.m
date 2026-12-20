function y = gammainc(x, a)
%GAMMAINC Regularized lower incomplete gamma function.
%   Y = GAMMAINC(X,A) = P(A,X) = (1/GAMMA(A)) * INT_0^X T^(A-1) EXP(-T) DT,
%   computed elementwise for real X >= 0 and A > 0.
%
%   Algorithm (clean-room): the standard incomplete-gamma evaluation
%   (Abramowitz & Stegun 6.5, Numerical Recipes ch.6): a power series for
%   X < A+1 and a Lentz continued fraction for the upper complement
%   Q(A,X) = 1 - P(A,X) otherwise. No MathWorks sources were consulted.
%
%   See also GAMMAINCINV, GAMMA, GAMMALN.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single')) || ~(strcmp(class(a), 'double') || strcmp(class(a), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if min(min(real(a))) <= 0
        error('MATLAB:gammainc:ANonPositive', 'A must be positive.');
    end
    if min(min(real(x))) < 0
        error('MATLAB:gammainc:XNonNegative', 'X must be nonnegative.');
    end

    nx = numel(x);
    na = numel(a);
    yv = zeros(1, nx + 1);
    for k = 1:nx
        xk = real(x(k));
        if na > 1
            ak = real(a(k));
        else
            ak = real(a(1));
        end

        if xk <= 0
            yv(1, k) = 0;
        elseif xk < ak + 1
            % Power series for P(A,X).
            ap = ak;
            ssum = 1 / ak;
            del = ssum;
            conv = 0;
            it = 0;
            while it < 500 && ~conv
                ap = ap + 1;
                del = del * xk / ap;
                ssum = ssum + del;
                if abs(del) < abs(ssum) * 1e-17
                    conv = 1;
                end
                it = it + 1;
            end
            yv(1, k) = ssum * exp(-xk + ak * log(xk) - gammaln(ak));
        else
            % Lentz continued fraction for Q(A,X).
            tiny = 1e-300;
            bcf = xk + 1 - ak;
            ccf = 1 / tiny;
            dcf = 1 / bcf;
            h = dcf;
            conv = 0;
            it = 0;
            while it < 500 && ~conv
                it = it + 1;
                an = -it * (it - ak);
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
            yv(1, k) = 1 - exp(-xk + ak * log(xk) - gammaln(ak)) * h;
        end
    end

    y = yv(1, 1:nx);
    if nx > 1 && size(x, 1) > size(x, 2)
        y = y.';
    end
end
