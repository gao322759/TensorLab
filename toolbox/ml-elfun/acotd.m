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
    % 不做 ±180 补偿：内核 atan 的虚轴分支已逐位对齐 R2026a（见 acot.m / atan.rs:351-370），
    % acotd(0.5i) = 90-31.4729i 直接成立。旧版按 sign(imag(x)) 补 ±180 会推偏 180 度。
    if numel(x) == 1
        if abs(x) == 0
            y = sign(1 / real(x)) * 90;   % R2026a 实测：+0 → +90，-0 → -90
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y(i0) = sign(1 ./ real(x(i0))) * 90;
        end
    end
end
