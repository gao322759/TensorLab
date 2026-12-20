function y = psi(x)
%PSI Digamma function.
%   Y = PSI(X) is the digamma function, the logarithmic derivative of the
%   gamma function, evaluated elementwise for real X.
%
%   Algorithm (clean-room): recurrence PSI(X+1) = PSI(X) + 1/X moves the
%   argument above 16, then the classical asymptotic (Stirling) series
%   PSI(Z) ~ LOG(Z) - 1/(2Z) - SUM B_2n/(2n Z^2n) is summed
%   (Abramowitz & Stegun 6.3.18). Nonpositive noninteger X use the
%   reflection formula PSI(X) = PSI(1-X) - PI/TAN(PI*X) (A&S 6.3.7).
%   The exact pole X = 0 returns -Inf and negative integer poles return
%   the one-sided limit +Inf.
%   No MathWorks sources were consulted.
%
%   See also GAMMA, GAMMALN.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~isreal(x)
        error('MATLAB:psi:ComplexInput', 'Complex input is not supported.');
    end

    nx = numel(x);
    yv = zeros(1, nx + 1);
    for k = 1:nx
        xk = real(x(k));
        if xk == 0
            yv(1, k) = -Inf;
        elseif xk < 0 && xk == floor(xk)
            yv(1, k) = Inf;
        elseif xk < 0
            % reflection: PSI(X) = PSI(1-X) - PI/TAN(PI*X)
            pen = -pi / tan(pi * xk);
            z = 1 - xk;
            r = 0;
            while z < 16
                r = r - 1 / z;
                z = z + 1;
            end
            iz2 = 1 / (z * z);
            ser = -0.5 / z - iz2 * (1 / 12 - iz2 * (1 / 120 - iz2 * (1 / 252 - iz2 * (1 / 240 - iz2 * (5 / 660)))));
            yv(1, k) = pen + r + log(z) + ser;
        else
            z = xk;
            r = 0;
            while z < 16
                r = r - 1 / z;
                z = z + 1;
            end
            iz2 = 1 / (z * z);
            ser = -0.5 / z - iz2 * (1 / 12 - iz2 * (1 / 120 - iz2 * (1 / 252 - iz2 * (1 / 240 - iz2 * (5 / 660)))));
            yv(1, k) = r + log(z) + ser;
        end
    end

    y = yv(1, 1:nx);
    if nx > 1 && size(x, 1) > size(x, 2)
        y = y.';
    end
end
