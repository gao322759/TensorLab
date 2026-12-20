function y = coth(x)
%COTH Hyperbolic cotangent.
%   Y = COTH(X) = COSH(X)/SINH(X) = 1/TANH(X). COTH(0) = Inf, COTH(Inf) = 1,
%   COTH(-Inf) = -1.
%
%   Algorithm (clean-room): COSH(X)./SINH(X). Definition per Abramowitz &
%   Stegun 4.5.3. Both operands overflow above |real(X)| ~ 710 and are Inf for
%   infinite real parts, so the raw quotient is NaN there; the exact limit is
%   sign(real(X)), which is restored afterwards (R2026a: coth(1000) = 1,
%   coth(-1000) = -1, coth(1e3+1i) = 1). NaN inputs stay NaN.
%   No MathWorks sources were consulted.
%
%   See also TANH, SECH, CSCH, COT.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = cosh(x) ./ sinh(x);
    k = find(isnan(real(y)) & ~isnan(real(x)));
    if ~isempty(k)
        if isreal(x)
            y(k) = sign(x(k));
        else
            y(k) = complex(sign(real(x(k))), 0);
        end
    end
end
