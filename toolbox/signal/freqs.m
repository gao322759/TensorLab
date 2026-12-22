function h = freqs(b, a, w)
%FREQS Analog filter frequency response.
%   H = FREQS(B,A,W) evaluates H(s) = B(s)/A(s) at s = j*W for each W.
%   H = FREQS(B,A,N) with a scalar N returns the response at N logarithmically
%   spaced frequencies between 0.01 and 10 rad/s (W = LOGSPACE(-2,1,N); verified
%   against MATLAB R2026a: N=3 -> [0.01 0.316228 10], N=10 -> 0.01 ... 10), and H
%   is then an N-by-1 column, matching MATLAB.
%   A SCALAR THIRD ARGUMENT IS ALWAYS THE POINT COUNT N, NEVER A FREQUENCY:
%   FREQS(B,A,1) is a single point at the right end of the logspace, W = 10
%   (MATLAB: LOGSPACE(-2,1,1) = 10). To evaluate at a chosen frequency pass a
%   vector, e.g. FREQS(B,A,[0 1]) for W = 0 and W = 1.
%
%   NOTE (2026-12-07): the imaginary unit is built with COMPLEX(0,1) instead of
%   the `1i` literal. RunMat resolves `1i` as `1 * i`, so inside a function body
%   (where `i` is unbound, or where a loop left `i` at the last index) the
%   literal degenerates to 0 or to the loop index and the response silently
%   loses its imaginary part. Reported as a kernel/parser defect; this file
%   must not rely on `1i` until that defect is fixed.
    arguments
        b
        a
        w
    end
    ww = w;
    if numel(w) == 1
        N = w;
        if ~(N >= 1)
            error('freqs:numPoints', 'number of points must be a positive scalar');
        end
        wc = zeros(N, 1);
        if N == 1
            wc(1) = 10;
        else
            for kk = 1:N
                wc(kk) = 10 ^ (-2 + 3 * (kk - 1) / (N - 1));
            end
        end
        ww = wc;
    end
    s = complex(0, 1) * ww;
    h = polyval(b, s) ./ polyval(a, s);
end
