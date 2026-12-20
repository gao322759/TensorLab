function y = asec(x)
%ASEC Inverse secant, in radians.
%   Y = ASEC(X) is the inverse secant of X, elementwise.
%   Real X with |X| >= 1 gives real Y in [0, pi]; |X| < 1 and complex X give
%   complex Y. ASEC(0) is the R2026a limit 0 + Inf*i and ASEC(Inf) = pi/2.
%
%   Algorithm (clean-room): Y = pi/2 - ASIN(1 ./ X), the principal-branch form of
%   sec^-1 x = pi/2 - csc^-1 x (Abramowitz & Stegun 4.4.38 with NIST DLMF
%   4.23.24). Written this way the complex branch comes from ASIN, whose RunMat
%   实现与 R2026a 一致；X==0 先替换为 1（1/0 不进入 ASIN），随后恢复极限
%   0 + Inf*i（构造为 ATAN(1i)）。No MathWorks sources were consulted.
%
%   See also SEC, ASECH, ASIN, ASECD.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = pi / 2 - asin(1 ./ (x + (abs(x) == 0)));
    if numel(x) == 1
        if abs(x) == 0
            % R2026a 实测：asec(+0)=0 + Inf*i，asec(-0)=pi - Inf*i
            if (1 / real(x)) > 0
                y = complex(0, Inf);
            else
                y = complex(pi, -Inf);
            end
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y = complex(real(y), imag(y));
            y(i0) = complex(0, Inf);
            j0 = i0(find((1 ./ real(x(i0))) < 0));
            if ~isempty(j0)
                y(j0) = complex(pi, -Inf);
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
