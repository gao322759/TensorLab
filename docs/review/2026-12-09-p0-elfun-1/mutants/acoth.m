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
    % 内核 atanh 在实部 < -1 时取到另一侧分支（实测 R2026a：MATLAB atanh(-2) =
    % -0.5493-1.5708i，内核返回 -0.5493+1.5708i）。acoth 的 1/x 落在小于 -1 的
    % 实轴上等价于原输入 imag==0 且 -1 < x < 0，这些元素取共轭复原。
    if numel(x) == 1
        if (imag(x) == 0) && (real(x) > -1) && (real(x) < 0)
            y = conj(y);
        end
        if abs(x) == 0
            s0 = sign(1 / real(x));   % R2026a 实测：+0 → +i*pi/2，-0 → -i*pi/2
            y = complex(0, s0 * (pi / 2));
        end
    else
        i1 = find((imag(x) == 0) & (real(x) > -1) & (real(x) < 0));
        if ~isempty(i1)
            y(i1) = conj(y(i1));
        end
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y = complex(real(y), imag(y));
            s0 = sign(1 ./ real(x(i0)));
            y(i0) = complex(0 * s0, s0 * (pi / 2));
        end
    end
    % ==== MUTANT（合成变异体，仅用于判别力实测，不进 toolbox\）====
    % 恢复修前语义：x == ±0 时不区分符号，一律取 +0 处的值 complex(0, pi/2)
    if numel(x) == 1
        if abs(x) == 0
            y = complex(0, pi/2);
        end
    else
        i0m = find(abs(x) == 0);
        if ~isempty(i0m)
            y = complex(real(y), imag(y));
            y(i0m) = complex(0, pi/2);
        end
    end
end
