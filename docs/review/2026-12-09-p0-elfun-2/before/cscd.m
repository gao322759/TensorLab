function y = cscd(x)
%CSCD Cosecant of angle in degrees.
%   Y = CSCD(X) is the cosecant of X, where X is in degrees, elementwise:
%   CSCD(X) = 1/SIND(X). CSCD(0) = Inf, CSCD(180) = Inf.
%
%   Algorithm (clean-room): reduce X modulo 360 into [0,360), fold into
%   [0,90] with the symmetry CSC(180 - A) = CSC(A) and CSC(360 - A) = -CSC(A)
%   (Abramowitz & Stegun 4.3.3), then evaluate 1/SIND of the folded small
%   angle. Folding avoids the cancellation of SIND near multiples of 180
%   degrees. Complex input uses the direct definition CSC(DEG2RAD(X)).
%   No MathWorks sources were consulted.
%
%   See also CSC, SIND, SECD, COTD, DEG2RAD.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~isreal(x)
        y = 1 ./ sind(x);
        return;
    end
    y = zeros(size(x));
    for k = 1:numel(x)
        xk = real(x(k));
        r = mod(xk, 360);
        s = 1;
        if r > 180
            r = 360 - r;
            s = -1;
        end
        if r > 90
            r = 180 - r;
        end
        y(k) = s / sind(r);
    end
end
