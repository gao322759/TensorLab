function [y, tf] = rmoutliers(A)
%RMOUTLIERS Remove outliers.
%   Y = RMOUTLIERS(A) removes elements that are more than three scaled
%   median absolute deviations from the median (MATLAB's default 'median'
%   method).  [Y,TF] = RMOUTLIERS(A) also returns the logical outlier flags.
%
%   Clean-room implementation of the median/MAD detector (NIST/SEMATECH
%   e-Handbook, sec. 1.3.5.6; scale factor 1.4826).
%   Documented gap: only vectors are supported (matrix row removal and the
%   other detector methods are not implemented).

    d = size(A);
    n = numel(A);
    if numel(d) ~= 2
        error('MATLAB:rmoutliers:invalidInput', 'A must be a vector.');
    end

    v = zeros(n, 1);
    for i = 1:n
        v(i) = A(i);
    end
    sorted = v;
    % insertion sort (needed for medians without reshaping)
    for i = 2:n
        key = sorted(i);
        j = i - 1;
        going = true;
        while j >= 1 && going
            if sorted(j) > key
                sorted(j + 1) = sorted(j);
                j = j - 1;
            else
                going = false;
            end
        end
        sorted(j + 1) = key;
    end
    if n == 0
        med = NaN;
    elseif mod(n, 2) == 1
        med = sorted((n + 1) / 2);
    else
        med = (sorted(n / 2) + sorted(n / 2 + 1)) / 2;
    end
    dev = zeros(n, 1);
    for i = 1:n
        dev(i) = abs(v(i) - med);
    end
    devs = dev;
    for i = 2:n
        key = devs(i);
        j = i - 1;
        going = true;
        while j >= 1 && going
            if devs(j) > key
                devs(j + 1) = devs(j);
                j = j - 1;
            else
                going = false;
            end
        end
        devs(j + 1) = key;
    end
    if n == 0
        mad = NaN;
    elseif mod(n, 2) == 1
        mad = devs((n + 1) / 2);
    else
        mad = (devs(n / 2) + devs(n / 2 + 1)) / 2;
    end
    thr = 3 * 1.4826 * mad;

    flags = zeros(n, 1);
    kept = zeros(n, 1);
    nk = 0;
    for i = 1:n
        if dev(i) > thr
            flags(i) = 1;
        else
            nk = nk + 1;
            kept(nk) = v(i);
        end
    end

    tfv = flags > 0;
    if d(1) == 1 && d(2) > 1
        y = zeros(1, nk);
        tf = zeros(1, n);
        for i = 1:nk
            y(1, i) = kept(i);
        end
        for i = 1:n
            tf(1, i) = tfv(i);
        end
        tf = tf > 0;
    else
        y = zeros(nk, 1);
        for i = 1:nk
            y(i) = kept(i);
        end
        tf = tfv;
    end
end
