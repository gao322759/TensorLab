function y = asind(x)
%ASIND Inverse sine in degrees.
%   Y = ASIND(X) is the inverse sine of X in degrees, computed elementwise.
%   Real X in [-1,1] gives real Y in [-90,90]; real X outside [-1,1] and complex
%   X give complex Y. ASIND(0) is exactly 0 and ASIND(1) is exactly 90.
%
%   Algorithm (clean-room): Y = (180/pi)*ASIN(X), the degree conversion of the
%   principal branch of the inverse sine. Branch points/cuts per NIST DLMF
%   4.23.19-4.23.20 and W. Kahan, "Branch cuts for complex elementary functions"
%   (1987); ASIN accuracy target per Cody & Waite (1980).
%   No MathWorks sources were consulted.
%
%   See also ASIN, SIND, ACOSD, ACSCD.

    cl = class(x);
    if ~strcmp(cl, 'double') && ~strcmp(cl, 'single')
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    y = asin(x) * (180 / pi);
end
