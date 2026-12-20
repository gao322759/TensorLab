function y = erfcx(x)
%ERFCX Scaled complementary error function.
%   Y = ERFCX(X) = EXP(X^2) * ERFC(X).
%
%   Algorithm (clean-room): for X < 3 the direct definition EXP(X^2)*ERFC(X)
%   is used. For X >= 3, where ERFC(X) loses relative accuracy through
%   cancellation in 1 - ERF(X), the scaled function is evaluated from its
%   integral representation
%       ERFCX(X) = (2/SQRT(PI)) * INT_0^INF EXP(-T^2 - 2*X*T) DT,
%   truncated at T = -X + SQRT(X^2 + 45) (tail EXP(-45) < 3E-20) and
%   integrated with composite Simpson's rule (8000 panels). References:
%   Abramowitz & Stegun 7.1.3, Numerical Recipes ch. 4. No MathWorks
%   sources were consulted.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~isreal(x)
        y = exp(x .^ 2) .* erfc(x);
        return;
    end
    y = zeros(size(x));
    for k = 1:numel(x)
        xk = real(x(k));
        if xk < 3
            y(k) = exp(xk * xk) * erfc(xk);
        elseif isinf(xk)
            y(k) = 0;
        else
            tmax = -xk + sqrt(xk * xk + 45);
            npan = 8000;
            hh = tmax / npan;
            tt = hh * (0:npan);
            ff = exp(-(tt .^ 2) - 2 * xk * tt);
            ww = ones(1, npan + 1);
            ww(2:2:npan) = 4;
            ww(3:2:npan) = 2;
            y(k) = 2 / sqrt(pi) * hh / 3 * sum(ww .* ff);
        end
    end
end
