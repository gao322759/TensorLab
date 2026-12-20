function y = interpft(x, n)
%INTERPFT 1-D interpolation using the FFT.
%   Y = INTERPFT(X,N) returns N equally spaced samples of the periodic
%   function whose first NUMEL(X) samples are X.
%
%   Clean-room implementation: zero-padding (or truncation) of the DFT
%   spectrum followed by an inverse FFT and the N/NUMEL(X) scale factor.
%   Documented gaps: one-dimensional input only, and no DIM argument.

    nx = numel(x);
    if nx < 2
        error('MATLAB:interpft:notEnoughSamples', 'At least two samples are required.');
    end
    if n < 1
        error('MATLAB:interpft:invalidLength', 'N must be a positive integer.');
    end

    d = size(x);
    isRow = false;
    if numel(d) == 2
        if d(1) == 1
            isRow = true;
        end
    end

    xc = zeros(nx, 1);
    for i = 1:nx
        xc(i) = x(i);
    end
    X = fft(xc);
    Y = zeros(n, 1);
    if n >= nx
        np = floor(nx / 2) + 1;
        for k = 1:np
            Y(k) = X(k);
        end
        nneg = nx - np;
        for k = 1:nneg
            Y(n - k + 1) = X(nx - k + 1);
        end
    else
        for k = 1:n
            Y(k) = X(k);
        end
    end
    yc = real(ifft(Y)) * (n / nx);

    if isRow
        y = zeros(1, n);
        for i = 1:n
            y(1, i) = yc(i);
        end
    else
        y = yc;
    end
end
