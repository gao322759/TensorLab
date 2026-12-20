function r = poissrnd(lambda, varargin)
%POISSRND Random numbers from the Poisson distribution.
%   R = POISSRND(LAMBDA) returns a random number from the Poisson distribution
%   with rate LAMBDA. LAMBDA may be an array, and then R has the same size.
%   R = POISSRND(LAMBDA,M,N) and R = POISSRND(LAMBDA,[M N]) return an M-by-N
%   array; R = POISSRND(LAMBDA,S) with a scalar S returns an S-by-S array.
%
%   Semantics measured on R2026a (docs/review/2026-12-10-poissrnd-primitive/POISSRND-TRUTH.md):
%     * LAMBDA is NOT rounded. LAMBDA = 2.5 draws a true Poisson(2.5)
%       (measured at N = 1e6: mean 2.500818, var 2.498885, kurt 3.395083,
%       skew 0.630705, min 0, max 13 - i.e. 3 + 1/2.5 = 3.4 and 1/sqrt(2.5) = 0.6325).
%     * LAMBDA < 0 and NaN return NaN with no error and no warning
%       (measured: disp = NaN, class double, lastwarn empty, stderr 0 bytes).
%     * LAMBDA = Inf returns Inf; LAMBDA = 0 returns 0.
%     * Output class follows LAMBDA: double in, double out; single in, single out
%       (measured: poissrnd(single(1)) returns class single).
%     * Integer-class LAMBDA fails inside rand on R2026a
%       (identifier MATLAB:rand:invalidPrototype, an internal leak). This file
%       rejects it with its own identifier instead of imitating that leak; the
%       identifier difference is registered, not hidden.
%     * A non-scalar LAMBDA combined with size arguments is an error
%       (stats:poissrnd:InputSizeMismatch).
%     * A non-numeric size argument is an error whose identifier is copied from
%       R2026a verbatim (MATLAB:NonScalarInput).
%     * Negative size dimensions become 0 (measured: poissrnd(5,-1,3) -> [0 3]).
%
%   Algorithm: exact inverse-transform sampling from the CDF below
%   LAMBDA = LAM_SWITCH, and the normal approximation
%   round(LAMBDA + sqrt(LAMBDA)*randn) at or above it. The branch point is not a
%   taste: the exact law differs from the normal one by skew 1/sqrt(LAMBDA) and
%   excess kurtosis 1/LAMBDA, so at LAMBDA = 1000 the residual skew (0.0316) is
%   1.3 standard errors of the skewness estimated from N = 1e4 samples (0.0245)
%   and it shrinks from there - see the scan table in
%   docs/review/2026-12-10-poissrnd-primitive/POISSRND-SCAN.md. Below the switch
%   the sampler is exact, so no approximation error exists there at all. The CDF
%   is accumulated in log space (log-gamma-free: log(k!) by summation) so that it
%   does not underflow up to LAMBDA just below the switch.
%
%   The size tail is genuinely variadic (no size argument, one vector, or one or
%   more scalars), so it arrives through VARARGIN; no nargin/varargin is used to
%   declare a fixed optional parameter.
    LAM_SWITCH = 1000;

    if ~(isa(lambda, 'double') || isa(lambda, 'single'))
        error('poissrnd:UnsupportedLambdaClass', ...
              'LAMBDA must be double or single.');
    end
    outIsSingle = isa(lambda, 'single');

    wantSize = [];
    if ~isempty(varargin)
        for i = 1:numel(varargin)
            if ~(isa(varargin{i}, 'double') || isa(varargin{i}, 'single'))
                % R2026a reports MATLAB:NonScalarInput here; identifier copied verbatim.
                error('MATLAB:NonScalarInput', 'Size arguments must be numeric.');
            end
        end
        if numel(varargin) == 1
            s = varargin{1};
            if numel(s) == 1
                wantSize = [s s];
            else
                wantSize = s(:)';
            end
        else
            wantSize = zeros(1, numel(varargin));
            for i = 1:numel(varargin)
                wantSize(i) = varargin{i};
            end
        end
        for i = 1:numel(wantSize)
            if wantSize(i) < 0
                wantSize(i) = 0;
            end
        end
        if numel(lambda) ~= 1
            error('stats:poissrnd:InputSizeMismatch', ...
                  'Size arguments are only allowed when LAMBDA is scalar.');
        end
        sz = wantSize;
    else
        sz = size(lambda);
    end

    if numel(lambda) == 1
        % single rate, output of size SZ
        lam = double(lambda);
        if isnan(lam) || lam < 0
            r = NaN + zeros(sz);
        elseif isinf(lam)
            r = Inf + zeros(sz);
        elseif lam == 0
            r = zeros(sz);
        elseif lam >= LAM_SWITCH
            r = round(lam + sqrt(lam) * randn(sz));
        else
            n = 1;
            for i = 1:numel(sz)
                n = n * sz(i);
            end
            kmax = ceil(lam + 12 * sqrt(lam) + 20);
            c = zeros(1, kmax + 1);
            loglam = log(lam);
            logfact = 0;
            acc = 0;
            for k = 0:kmax
                if k > 0
                    logfact = logfact + log(k);
                end
                acc = acc + exp(-lam + k * loglam - logfact);
                c(k + 1) = acc;
            end
            u = rand(n, 1);
            cnt = zeros(n, 1);
            for k = 1:(kmax + 1)
                cnt = cnt + (u > c(k));
            end
            r = reshape(cnt, sz);
        end
    else
        % element-wise rate: the output takes the shape of LAMBDA
        lam = double(lambda(:));
        n = numel(lam);
        out = zeros(n, 1);
        allFast = 1;
        for k = 1:n
            if isnan(lam(k)) || isinf(lam(k)) || lam(k) < LAM_SWITCH
                allFast = 0;
            end
        end
        if allFast
            out = round(lam + sqrt(lam) .* randn(n, 1));
        else
            for k = 1:n
                lk = lam(k);
                if isnan(lk) || lk < 0
                    out(k) = NaN;
                elseif isinf(lk)
                    out(k) = Inf;
                elseif lk == 0
                    out(k) = 0;
                elseif lk >= LAM_SWITCH
                    out(k) = round(lk + sqrt(lk) * randn());
                else
                    kmax = ceil(lk + 12 * sqrt(lk) + 20);
                    c = zeros(1, kmax + 1);
                    loglam = log(lk);
                    logfact = 0;
                    acc = 0;
                    for j = 0:kmax
                        if j > 0
                            logfact = logfact + log(j);
                        end
                        acc = acc + exp(-lk + j * loglam - logfact);
                        c(j + 1) = acc;
                    end
                    u = rand();
                    cnt = 0;
                    for j = 1:(kmax + 1)
                        cnt = cnt + (u > c(j));
                    end
                    out(k) = cnt;
                end
            end
        end
        r = reshape(out, sz);
    end

    if outIsSingle
        r = single(r);
    end
end
