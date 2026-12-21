function y = acoth(x)
%ACOTH Inverse hyperbolic cotangent.
%   Y = ACOTH(X) is the inverse hyperbolic cotangent of X, elementwise.
%   Real X with |X| > 1 gives real Y; |X| < 1 and complex X give complex Y;
%   ACOTH(1) = Inf, ACOTH(-1) = -Inf and ACOTH(0) = 0 + pi/2*i.
%
%   Algorithm (clean-room): Y = ATANH(1 ./ X). X==0 is replaced by 1 before the
%   reciprocal (so 1/0 never enters ATANH) and then restored to the limit
%   0 + pi/2*i, which equals ACOSH(0). Identity from Abramowitz & Stegun 4.6.39
%   (coth^-1 x = tanh^-1 1/x); branch cuts per NIST DLMF 4.37.3 and W. Kahan
%   (1987). No MathWorks sources were consulted.
%
%   The complex branch is carried by the kernel ATANH alone. Its R2026a values on
%   the real cut outside [-1,1] follow sign(x) (ATANH(-2) = -0.5493-1.5708i), so
%   1/x < -1 (i.e. -1 < X < 0) already yields the R2026a imaginary part and the
%   m layer adds no conjugate correction.
%
%   See also COTH, ATANH, ACSCH, ACOTH.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = atanh(1 ./ (x + (abs(x) == 0)));
    % ±0 保留符号：acoth(+0) = +i*pi/2，acoth(-0) = -i*pi/2（R2026a 实测）
    if numel(x) == 1
        if abs(x) == 0
            s0 = sign(1 / real(x));
            y = complex(0, s0 * (pi / 2));
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y = complex(real(y), imag(y));
            s0 = sign(1 ./ real(x(i0)));
            y(i0) = complex(0 * s0, s0 * (pi / 2));
        end
    end
end
