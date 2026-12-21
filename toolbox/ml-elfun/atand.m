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
%   For purely imaginary X the kernel ATAN already follows the R2026a branch
%   (atan.rs:351-370: atan(2i) = -pi/2+0.5493i, atan(-2i) = +pi/2-0.5493i), so
%   ATAND(2i) = -90+31.4729i and ATAND(-2i) = 90-31.4729i without any extra
%   correction; the former -180*sign(imag(X)) repair targeted the pre-fix kernel
%   branch and now shifts both projections by 180 degrees.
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
end
