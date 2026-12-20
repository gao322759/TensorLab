function y = atand(x)
%ATAND Inverse tangent of angle in degrees.
%   Y = ATAND(X) is the inverse tangent of X, expressed in degrees,
%   elementwise: ATAND(X) = ATAN(X) * 180/PI. ATAND(Inf) = 90,
%   ATAND(-Inf) = -90, ATAND(1i) = 0 + Inf*i.
%
%   Algorithm (clean-room): ATAN(X) rescaled by 180/PI. The rescaling is applied
%   to the real and imaginary parts separately: a plain complex multiplication
%   (ATAN(X).*(180/PI)) turns a real part of 0 into NaN as soon as the imaginary
%   part is Inf, because IEEE evaluates 0*Inf = NaN on the cross terms.
%   For purely imaginary X with |X| > 1 the kernel ATAN returns the real part
%   with the opposite sign (registered toolbox gap, same defect as ATAN(2i)
%   returning -pi/2 where R2026a gives +pi/2); the real part is therefore
%   corrected by -180*sign(imag(X)). This is a local bypass, not a root fix.
%   No MathWorks sources were consulted.
%
%   See also ATAN, TAND, ATAN2D.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    a = atan(x);
    if isreal(a)
        y = a .* (180 / pi);
    else
        y = complex(real(a) .* (180 / pi), imag(a) .* (180 / pi));
    end
    if isreal(x)
        return;
    end
    if numel(x) == 1
        if (real(x) == 0) && (abs(x) > 1)
            y = complex(real(y) - 180 * sign(imag(x)), imag(y));
        end
    else
        i2 = find((real(x) == 0) & (abs(x) > 1));
        if ~isempty(i2)
            y(i2) = complex(real(y(i2)) - 180 * sign(imag(x(i2))), imag(y(i2)));
        end
    end
end
