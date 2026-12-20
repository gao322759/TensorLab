function y = cotd(x)
%COTD Cotangent of angle in degrees.
%   Y = COTD(X) is the cotangent of X, where X is in degrees, elementwise:
%   COTD(X) = 1/TAND(X). COTD(0) = Inf, COTD(180) = -Inf.
%
%   Algorithm (clean-room): reduce X modulo 180 into [0,180), then fold into
%   [0,90] with COT(180 - A) = -COT(A) (Abramowitz & Stegun 4.3.3) and
%   evaluate COSD/SIND of the folded angle. The folding subtracts in the
%   degree domain, where 180 - X is exact for X close to 180, so no
%   cancellation occurs near the singularities. Exact multiples of 180
%   return the IEEE pole value of COSD(X)/SIND(X) (+Inf for 0, -Inf for 180).
%   Complex input uses the direct definition COS(DEG2RAD(X))/SIN(DEG2RAD(X)).
%   No MathWorks sources were consulted.
%
%   See also COT, TAND, SIND, COSD, DEG2RAD.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~isreal(x)
        y = cosd(x) ./ sind(x);
        return;
    end
    y = zeros(size(x));
    for k = 1:numel(x)
        xk = real(x(k));
        r = mod(xk, 180);
        if r == 0
            y(k) = cosd(xk) / sind(xk);
        else
            s = 1;
            if r > 90
                r = 180 - r;
                s = -1;
            end
            y(k) = s * cosd(r) / sind(r);
        end
    end
end
