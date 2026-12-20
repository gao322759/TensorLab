function y = acosd(x)
%ACOSD Inverse cosine in degrees.
%   Y = ACOSD(X) is the inverse cosine of X in degrees, computed elementwise.
%   Real X in [-1,1] gives real Y in [0,180]; real X outside [-1,1] and complex
%   X give complex Y. ACOSD(0) is exactly 90 and ACOSD(1) is exactly 0.
%
%   Algorithm (clean-room): Y = (180/pi)*ACOS(X), the degree conversion of the
%   principal branch of the inverse cosine; branch points and cuts per NIST DLMF
%   4.23.19-4.23.20, Abramowitz & Stegun 4.4.20-4.4.22 and the cut conventions of
%   W. Kahan, "Branch cuts for complex elementary functions" (1987); ACOS
%   accuracy target per Cody & Waite, "Software Manual for the Elementary
%   Functions" (1980). No MathWorks sources were consulted.
%
%   See also ACOS, COSD, ASIND, ACOTD.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = acos(x) * (180 / pi);
    % RunMat 内核 acos 在实轴 x>1 上取到另一侧分支（实测 R2026a：MATLAB acos(2) =
    % 0+1.3169i，内核返回 0-1.3169i；acos(-2) 内核正确）。这些元素取共轭即可复原，
    % 真正复数输入（imag ~= 0）已经一致，不动。
    if numel(x) == 1
        if (imag(x) == 0) && (real(x) > 1)
            y = conj(y);
        end
    else
        i1 = find((imag(x) == 0) & (real(x) > 1));
        if ~isempty(i1)
            y(i1) = conj(y(i1));
        end
    end
end
