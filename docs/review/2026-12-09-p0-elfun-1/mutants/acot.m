function y = acot(x)
%ACOT Inverse cotangent, in radians.
%   Y = ACOT(X) is the inverse cotangent of X, computed elementwise.
%   For real X, Y lies in (-pi/2, pi/2] with ACOT(0) = pi/2, ACOT(Inf) = 0 and
%   ACOT(-Inf) = -0; complex X is supported (ACOT(1i) = -Inf*i).
%
%   Algorithm (clean-room): Y = ATAN(1 ./ X). X==0 is replaced by 1 before the
%   reciprocal (so 1/0 never enters ATAN) and the element restored to the limit
%   pi/2 afterwards. Identity from Abramowitz & Stegun 4.4.9
%   (cot^-1 x = tan^-1 1/x); branch cut per NIST DLMF 4.23.23 and W. Kahan
%   (1987). No MathWorks sources were consulted.
%
%   See also COT, ACOTD, ATAN, ACSC.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = atan(1 ./ (x + (abs(x) == 0)));
    % 内核 atan 在虚轴 |Im z|>1 上取到另一侧分支（实测 R2026a：MATLAB atan(2i) =
    % -pi/2+0.5493i，内核返回 +pi/2+0.5493i）。acot 的 1/x 落在该集合上等价于
    % 原输入纯虚且 |x|<1，此时整体相差 ±pi，按 sign(imag(x)) 补回。
    if numel(x) == 1
        if (real(x) == 0) && (imag(x) ~= 0) && (abs(x) < 1)
            y = y + pi * sign(imag(x));
        end
        if abs(x) == 0
            y = sign(1 / real(x)) * (pi / 2);   % R2026a 实测：+0 → +pi/2，-0 → -pi/2
        end
    else
        i2 = find((real(x) == 0) & (imag(x) ~= 0) & (abs(x) < 1));
        if ~isempty(i2)
            y(i2) = y(i2) + pi * sign(imag(x(i2)));
        end
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y(i0) = sign(1 ./ real(x(i0))) * (pi / 2);
        end
    end
    % ==== MUTANT（合成变异体，仅用于判别力实测，不进 toolbox\）====
    % 恢复修前语义：x == ±0 时不区分符号，一律取 +0 处的值 pi/2
    if numel(x) == 1
        if abs(x) == 0
            y = pi/2;
        end
    else
        i0m = find(abs(x) == 0);
        if ~isempty(i0m)
            y = complex(real(y), imag(y));
            y(i0m) = pi/2;
        end
    end
end
