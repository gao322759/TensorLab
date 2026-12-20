function y = detrend(x, method)
%DETREND Remove linear trend.
%   Y = DETREND(X) removes the best-fit straight line from X.  For a matrix,
%   each column is detrended separately.  Y = DETREND(X,'constant') removes
%   the mean instead.
%
%   Clean-room implementation: ordinary least squares (mean-centred normal
%   equations).

    arguments
        x
        method = 'linear'
    end

    if ~(strcmp(method, 'linear') || strcmp(method, 'constant'))
        error('MATLAB:detrend:invalidMethod', 'Only linear and constant detrending are supported.');
    end

    d = size(x);
    if numel(d) ~= 2
        error('MATLAB:detrend:invalidInput', 'Input must be a vector or matrix.');
    end

    isMatrix = false;
    if d(1) > 1 && d(2) > 1
        isMatrix = true;
    end

    if isMatrix
        n = d(1);
        y = zeros(n, d(2));
        for j = 1:d(2)
            xm = 0;
            for i = 1:n
                xm = xm + x(i, j);
            end
            xm = xm / n;
            if strcmp(method, 'constant')
                for i = 1:n
                    y(i, j) = x(i, j) - xm;
                end
            else
                tm = (n + 1) / 2;
                stt = 0;
                for i = 1:n
                    stt = stt + (i - tm) * (i - tm);
                end
                stx = 0;
                for i = 1:n
                    stx = stx + (i - tm) * (x(i, j) - xm);
                end
                slope = stx / stt;
                for i = 1:n
                    y(i, j) = x(i, j) - (xm + slope * (i - tm));
                end
            end
        end
        return;
    end

    n = numel(x);
    if n < 2
        y = zeros(size(x));
        return;
    end
    xv = zeros(n, 1);
    for i = 1:n
        xv(i) = x(i);
    end
    xm = 0;
    for i = 1:n
        xm = xm + xv(i);
    end
    xm = xm / n;
    yv = zeros(n, 1);
    if strcmp(method, 'constant')
        for i = 1:n
            yv(i) = xv(i) - xm;
        end
    else
        tm = (n + 1) / 2;
        stt = 0;
        for i = 1:n
            stt = stt + (i - tm) * (i - tm);
        end
        stx = 0;
        for i = 1:n
            stx = stx + (i - tm) * (xv(i) - xm);
        end
        slope = stx / stt;
        for i = 1:n
            yv(i) = xv(i) - (xm + slope * (i - tm));
        end
    end
    if d(1) == 1 && d(2) > 1
        y = yv';
    else
        y = yv;
    end
end
