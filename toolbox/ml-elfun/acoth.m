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
%   See also COTH, ATANH, ACSCH, ACOTH.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = atanh(1 ./ (x + (abs(x) == 0)));
    % 只有复数类输入才需要共轭复原：real X 的 1./X 走内核实数 atanh，而
    % atanh_real_outside_domain 已按 R2026a 给出 copysign(pi/2, x)
    % （atanh.rs:495-503：atanh(-2) = -0.5493-1.5708i），故 acoth(-0.5) 本来就对；
    % 复数类的 1./X 落到 num-complex 的 atanh(+pi/2 约定) 才偏号，那一支用 conj 补。
    if numel(x) == 1
        if ~isreal(x) && (imag(x) == 0) && (real(x) > -1) && (real(x) < 0)
            y = conj(y);
        end
        if abs(x) == 0
            s0 = sign(1 / real(x));   % R2026a 实测：+0 → +i*pi/2，-0 → -i*pi/2
            y = complex(0, s0 * (pi / 2));
        end
    else
        if ~isreal(x)
            i1 = find((imag(x) == 0) & (real(x) > -1) & (real(x) < 0));
            if ~isempty(i1)
                y(i1) = conj(y(i1));
            end
        end
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y = complex(real(y), imag(y));
            s0 = sign(1 ./ real(x(i0)));
            y(i0) = complex(0 * s0, s0 * (pi / 2));
        end
    end
end
