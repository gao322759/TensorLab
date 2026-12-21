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
    % 不做 ±pi 补偿：内核 atan 的虚轴分支已逐位对齐 R2026a（atan.rs:351-370：
    % atan(2i) = -pi/2+0.5493i，atan(-2i) = +pi/2-0.5493i），故 acot(0.5i) =
    % atan(-2i) = +pi/2-0.5493i 直接成立。旧版按 sign(imag(x)) 补 ±pi 是针对修前
    % 内核分支写的，现会把纯虚 |x|<1 的结果整体推偏 pi。
    if numel(x) == 1
        if abs(x) == 0
            y = sign(1 / real(x)) * (pi / 2);   % R2026a 实测：+0 → +pi/2，-0 → -pi/2
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y(i0) = sign(1 ./ real(x(i0))) * (pi / 2);
        end
    end
end
