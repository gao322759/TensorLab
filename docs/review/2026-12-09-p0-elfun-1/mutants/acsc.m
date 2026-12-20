function y = acsc(x)
%ACSC Inverse cosecant, in radians.
%   Y = ACSC(X) is the inverse cosecant of X, elementwise.
%   Real X with |X| >= 1 gives real Y in [-pi/2, pi/2]; |X| < 1 and complex X
%   give complex Y. ACSC(0) is the R2026a limit pi/2 - Inf*i and ACSC(Inf) = 0.
%
%   Algorithm (clean-room): Y = ASIN(1 ./ X). X==0 is replaced by 1 before the
%   reciprocal (so 1/0 never enters ASIN) and then restored to the exact limit
%   pi/2 - Inf*i, built as pi/2 + ATAN(-1i). Identity from Abramowitz & Stegun
%   4.4.40 (csc^-1 x = sin^-1 1/x); branch cuts per NIST DLMF 4.23.25 and
%   W. Kahan (1987). No MathWorks sources were consulted.
%
%   See also CSC, ACSCH, ASIN, ACSCD.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = asin(1 ./ (x + (abs(x) == 0)));
    if numel(x) == 1
        if abs(x) == 0
            s0 = sign(1 / real(x));   % R2026a 实测：acsc(+0)=pi/2 - Inf*i，acsc(-0)=-pi/2 + Inf*i
            y = complex(s0 * (pi / 2), -s0 * Inf);
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y = complex(real(y), imag(y));
            s0 = sign(1 ./ real(x(i0)));
            y(i0) = complex(s0 * (pi / 2), -s0 * Inf);
        end
    end
    % ==== MUTANT（合成变异体，仅用于判别力实测，不进 toolbox\）====
    % 恢复修前语义：x == ±0 时不区分符号，一律取 +0 处的值 complex(pi/2, -Inf)
    if numel(x) == 1
        if abs(x) == 0
            y = complex(pi/2, -Inf);
        end
    else
        i0m = find(abs(x) == 0);
        if ~isempty(i0m)
            y = complex(real(y), imag(y));
            y(i0m) = complex(pi/2, -Inf);
        end
    end
end
