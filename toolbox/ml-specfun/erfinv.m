function y = erfinv(x)
%ERFINV Inverse error function via Halley iteration.
%   Y such that ERF(Y) = X.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    yv = zeros(1, numel(x) + 1);
    for k = 1:numel(x)
        xk = real(x(k));
        if xk <= -1
            yv(1, k) = -Inf;
        elseif xk >= 1
            yv(1, k) = Inf;
        elseif xk == 0
            yv(1, k) = 0;
        else
            % Initial guess: linear near 0 (erfinv'(0) = sqrt(pi)/2 ~ 0.8862)
            t = 0.886226925452758 * xk;
            % Halley iteration
            it = 0;
            while it < 30
                fx = erf(t) - xk;
                fpx = 2 / sqrt(pi) * exp(-t * t);
                if abs(fpx) < 1e-30
                    it = 30;
                elseif abs(fx) < 1e-14
                    it = 30;
                else
                    fppx = -4 / sqrt(pi) * t * exp(-t * t);
                    delta = 2 * fx * fpx / (2 * fpx * fpx - fx * fppx);
                    t = t - delta;
                    if ~isfinite(t)
                        t = 0.886226925452758 * xk;
                        it = 30;
                    end
                end
                it = it + 1;
            end
            yv(1, k) = t;
        end
    end
    y = yv(1, 1:numel(x));
    if numel(x) > 1 && size(x, 1) > size(x, 2)
        y = y.';
    end
end
