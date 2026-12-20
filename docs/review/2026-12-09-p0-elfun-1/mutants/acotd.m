function y = acotd(x)
%ACOTD Inverse cotangent in degrees.
%   Y = ACOTD(X) is the inverse cotangent of X in degrees, elementwise.
%   For real X, Y lies in (-90, 90] with ACOTD(0) = 90, ACOTD(Inf) = 0 and
%   ACOTD(-Inf) = -0; complex X is supported (ACOTD(1i) = -Inf*i).
%
%   Algorithm (clean-room): Y = (180/pi)*ATAN(1 ./ X) with the X==0 element
%   restored to the limit 90 (so 1/0 never enters ATAN). Identity from
%   Abramowitz & Stegun 4.4.9; branch cut per NIST DLMF 4.23.23.
%   No MathWorks sources were consulted.
%
%   See also COTD, ACOT, ATAND, ACSCD.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = atan(1 ./ (x + (abs(x) == 0))) * (180 / pi);
    % 内核 atan 在虚轴 |Im z|>1 上取到另一侧分支（见 acot.m）；纯虚 |x|<1 的输入
    % 整体相差 ±180 度，按 sign(imag(x)) 补回。
    if numel(x) == 1
        if (real(x) == 0) && (imag(x) ~= 0) && (abs(x) < 1)
            y = y + 180 * sign(imag(x));
        end
        if abs(x) == 0
            y = sign(1 / real(x)) * 90;   % R2026a 实测：+0 → +90，-0 → -90
        end
    else
        i2 = find((real(x) == 0) & (imag(x) ~= 0) & (abs(x) < 1));
        if ~isempty(i2)
            y(i2) = y(i2) + 180 * sign(imag(x(i2)));
        end
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y(i0) = sign(1 ./ real(x(i0))) * 90;
        end
    end
    % ==== MUTANT（合成变异体，仅用于判别力实测，不进 toolbox\）====
    % 恢复修前语义：x == ±0 时不区分符号，一律取 +0 处的值 90
    if numel(x) == 1
        if abs(x) == 0
            y = 90;
        end
    else
        i0m = find(abs(x) == 0);
        if ~isempty(i0m)
            y = complex(real(y), imag(y));
            y(i0m) = 90;
        end
    end
end
