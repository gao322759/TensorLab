function y = asecd(x)
%ASECD Inverse secant in degrees.
%   Y = ASECD(X) is the inverse secant of X in degrees, elementwise.
%   Real X with |X| >= 1 gives real Y in [0, 180]; |X| < 1 and complex X give
%   complex Y. ASECD(0) is the R2026a limit 0 + Inf*i and ASECD(Inf) = 90.
%
%   Algorithm (clean-room): Y = 90 - (180/pi)*ASIN(1 ./ X), the degree form of
%   sec^-1 x = pi/2 - csc^-1 x (Abramowitz & Stegun 4.4.38, NIST DLMF 4.23.24).
%   X==0 先替换为 1（1/0 不进入 ASIN），随后恢复极限 0 + Inf*i（构造为
%   (180/pi)*ATAN(1i)）。No MathWorks sources were consulted.
%
%   See also SECD, ASEC, ASIND, ASECH.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = 90 - asin(1 ./ (x + (abs(x) == 0))) * (180 / pi);
    if numel(x) == 1
        if abs(x) == 0
            % R2026a 实测：asecd(+0)=0 + Inf*i，asecd(-0)=180 - Inf*i
            if (1 / real(x)) > 0
                y = complex(0, Inf);
            else
                y = complex(180, -Inf);
            end
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y = complex(real(y), imag(y));
            y(i0) = complex(0, Inf);
            j0 = i0(find((1 ./ real(x(i0))) < 0));
            if ~isempty(j0)
                y(j0) = complex(180, -Inf);
            end
        end
    end
    % ==== MUTANT（合成变异体，仅用于判别力实测，不进 toolbox\）====
    % 恢复修前语义：x == ±0 时不区分符号，一律取 +0 处的值 complex(0, Inf)
    if numel(x) == 1
        if abs(x) == 0
            y = complex(0, Inf);
        end
    else
        i0m = find(abs(x) == 0);
        if ~isempty(i0m)
            y = complex(real(y), imag(y));
            y(i0m) = complex(0, Inf);
        end
    end
end
