function Y = smoothdata2(A, method, window)
%SMOOTHDATA2 Smooth 2-D noisy data (moving-mean subset).
%   Y = SMOOTHDATA2(A) smooths A with a 2-D moving mean.  Y =
%   SMOOTHDATA2(A,'movmean',W) uses the W-by-W window; windows shrink at the
%   borders (MATLAB R2026a behaviour).
%
%   Clean-room implementation.  Documented gaps: only 'movmean' is
%   supported and the default window rule is approximated by W=5.

    arguments
        A
        method = 'movmean'
        window = 5
    end

    if ~strcmp(method, 'movmean')
        error('MATLAB:smoothdata2:invalidMethod', 'Only moving-mean smoothing is supported.');
    end
    d = size(A);
    if numel(d) ~= 2
        error('MATLAB:smoothdata2:invalidInput', 'A must be a matrix.');
    end
    m = d(1);
    n = d(2);
    h = floor(window / 2);
    Y = zeros(m, n);
    for i = 1:m
        ilo = i - h;
        if ilo < 1
            ilo = 1;
        end
        ihi = i + h;
        if ihi > m
            ihi = m;
        end
        for j = 1:n
            jlo = j - h;
            if jlo < 1
                jlo = 1;
            end
            jhi = j + h;
            if jhi > n
                jhi = n;
            end
            s = 0;
            for ii = ilo:ihi
                for jj = jlo:jhi
                    s = s + A(ii, jj);
                end
            end
            Y(i, j) = s / ((ihi - ilo + 1) * (jhi - jlo + 1));
        end
    end
end
