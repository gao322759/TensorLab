function y = acscd(x)
%ACSCD Inverse cosecant in degrees.
%   Y = ACSCD(X) is the inverse cosecant of X in degrees, elementwise.
%   Real X with |X| >= 1 gives real Y in [-90, 90]; |X| < 1 and complex X give
%   complex Y. ACSCD(0) is the R2026a limit 90 - Inf*i and ACSCD(Inf) = 0.
%
%   Algorithm (clean-room): Y = (180/pi)*ASIN(1 ./ X). X==0 is replaced by 1
%   before the reciprocal (so 1/0 never enters ASIN) and then restored to the
%   exact limit 90 - Inf*i, built as 90 + (180/pi)*ATAN(-1i). Identity from
%   Abramowitz & Stegun 4.4.40; branch cuts per NIST DLMF 4.23.25 and W. Kahan
%   (1987). No MathWorks sources were consulted.
%
%   See also CSCD, ACSC, ASIND, ACSCH.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = asin(1 ./ (x + (abs(x) == 0))) * (180 / pi);
    if numel(x) == 1
        if abs(x) == 0
            s0 = sign(1 / real(x));   % R2026a 实测：acscd(+0)=90 - Inf*i，acscd(-0)=-90 + Inf*i
            y = complex(s0 * 90, -s0 * Inf);
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y = complex(real(y), imag(y));
            s0 = sign(1 ./ real(x(i0)));
            y(i0) = complex(s0 * 90, -s0 * Inf);
        end
    end
    % ==== MUTANT（合成变异体，仅用于判别力实测，不进 toolbox\）====
    % 恢复修前语义：x == ±0 时不区分符号，一律取 +0 处的值 complex(90, -Inf)
    if numel(x) == 1
        if abs(x) == 0
            y = complex(90, -Inf);
        end
    else
        i0m = find(abs(x) == 0);
        if ~isempty(i0m)
            y = complex(real(y), imag(y));
            y(i0m) = complex(90, -Inf);
        end
    end
end
