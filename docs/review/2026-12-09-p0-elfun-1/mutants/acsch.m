function y = acsch(x)
%ACSCH Inverse hyperbolic cosecant.
%   Y = ACSCH(X) is the inverse hyperbolic cosecant of X, elementwise.
%   Real X gives real Y except ACSCH(0) = Inf; complex X is supported and
%   ACSCH(1i) = -pi/2*i.
%
%   Algorithm (clean-room): Y = ASINH(1 ./ X). X==0 is replaced by 1 before the
%   reciprocal (avoids Inf entering ASINH) and restored to Inf. Identity from
%   Abramowitz & Stegun 4.6.41 (csch^-1 x = sinh^-1 1/x); branch cuts per NIST
%   DLMF 4.37.5 and W. Kahan (1987). No MathWorks sources were consulted.
%
%   See also CSCH, ACSC, ASINH, ACOTH.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = asinh(1 ./ (x + (abs(x) == 0)));
    if numel(x) == 1
        if abs(x) == 0
            y = sign(1 / real(x)) * Inf;   % R2026a 实测：+0 → +Inf，-0 → -Inf
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y(i0) = sign(1 ./ real(x(i0))) * Inf;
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
