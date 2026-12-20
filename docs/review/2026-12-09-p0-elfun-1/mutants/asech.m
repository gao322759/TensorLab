function y = asech(x)
%ASECH Inverse hyperbolic secant.
%   Y = ASECH(X) is the inverse hyperbolic secant of X, elementwise.
%   Real X in (0, 1] gives real Y in [0, Inf); other real X and complex X give
%   complex Y. ASECH(0) = Inf and ASECH(-1) = 0 + pi*i.
%
%   Algorithm (clean-room): Y = ACOSH(1 ./ X). X==0 is replaced by 1 before the
%   reciprocal (avoids Inf entering ACOSH) and restored to Inf. Identity from
%   Abramowitz & Stegun 4.6.42 (sech^-1 x = cosh^-1 1/x); branch cuts per NIST
%   DLMF 4.37.6 and W. Kahan (1987). No MathWorks sources were consulted.
%
%   See also SECH, ASEC, ACOSH, ACSCH.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = acosh(1 ./ (x + (abs(x) == 0)));
    if numel(x) == 1
        if abs(x) == 0
            y = Inf;
            if (1 / real(x)) < 0
                y = NaN;   % R2026a 实测：asech(+0)=Inf 但 asech(-0)=NaN（非对称）
            end
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y(i0) = Inf;
            j0 = i0(find((1 ./ real(x(i0))) < 0));
            if ~isempty(j0)
                y(j0) = NaN;
            end
        end
    end
    % ==== MUTANT（合成变异体，仅用于判别力实测，不进 toolbox\）====
    % 恢复修前语义：x == ±0 时不区分符号，一律取 +0 处的值 Inf
    if numel(x) == 1
        if abs(x) == 0
            y = Inf;
        end
    else
        i0m = find(abs(x) == 0);
        if ~isempty(i0m)
            y = complex(real(y), imag(y));
            y(i0m) = Inf;
        end
    end
end
