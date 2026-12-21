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
%   The complex branch is carried by the kernel ATAN alone (R2026a principal
%   values), so ACOTD(0.5i) = 90-31.4729i, i.e. exactly ACOT(0.5i) rescaled by
%   180/pi; no m-layer branch correction is applied.
%
%   See also COTD, ACOT, ATAND, ACSCD.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = atan(1 ./ (x + (abs(x) == 0))) * (180 / pi);
    % ±0 保留符号：acotd(+0) = +90，acotd(-0) = -90（R2026a 实测）
    if numel(x) == 1
        if abs(x) == 0
            y = sign(1 / real(x)) * 90;
        end
    else
        i0 = find(abs(x) == 0);
        if ~isempty(i0)
            y(i0) = sign(1 ./ real(x(i0))) * 90;
        end
    end
end
