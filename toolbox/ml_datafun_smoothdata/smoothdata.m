function y = smoothdata(x, method, window)
%SMOOTHDATA Smooth noisy data (moving-mean subset).
%   Y = SMOOTHDATA(X) smooths X with a moving mean.  Y = SMOOTHDATA(X,
%   'movmean',W) uses the window length W; end windows shrink to the
%   available samples (MATLAB R2026a behaviour).
%
%   Clean-room implementation.  Documented gaps: only 'movmean' is
%   supported, the default window rule is approximated by W=5, and input
%   must be a vector.

    arguments
        x
        method = 'movmean'
        window = 5
    end

    if ~strcmp(method, 'movmean')
        error('MATLAB:smoothdata:invalidMethod', 'Only moving-mean smoothing is supported.');
    end
    d = size(x);
    n = numel(x);
    if numel(d) ~= 2
        error('MATLAB:smoothdata:invalidInput', 'Input must be a vector.');
    end
    if d(1) > 1 && d(2) > 1
        error('MATLAB:smoothdata:invalidInput', 'Only vector inputs are supported.');
    end

    v = zeros(n, 1);
    for i = 1:n
        v(i) = x(i);
    end
    h = floor(window / 2);
    out = zeros(n, 1);
    for i = 1:n
        lo = i - h;
        if lo < 1
            lo = 1;
        end
        hi = i + h;
        if hi > n
            hi = n;
        end
        s = 0;
        for k = lo:hi
            s = s + v(k);
        end
        out(i) = s / (hi - lo + 1);
    end
    if d(1) == 1 && d(2) > 1
        y = out';
    else
        y = out;
    end
end
