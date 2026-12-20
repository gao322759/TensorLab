function [n, Wn, beta, ftype] = kaiserord(f, a, dev, fs)
%KAISERORD Kaiser window filter order estimate (R2026a convention).
%   [N,WN,BETA,FTYPE] = KAISERORD(F,A,DEV,FS) estimates the FIR order needed
%   to meet the band specification F/A/DEV sampled at FS.
%
%   F is the list of TRANSITION-band edges: NUMEL(F) must be 2*NUMEL(A)-2,
%   i.e. one (start, end) pair per transition between adjacent bands.  This is
%   the R2026a convention; an older TensorLab form accepted 2*NUMEL(A) edges
%   (band edges) and is no longer supported (see
%   docs/review/2026-12-07-kaiserord-bands-toolbox-lead.md).
%
%   WN(k) = centre of the k-th transition; the order comes from Kaiser's
%   empirical rule with DW = narrowest transition, and is rounded up to an even
%   value when the Nyquist edge is a passband (R2026a behaviour).
%
%   Formulas from Oppenheim & Schafer, Discrete-Time Signal Processing, 3rd
%   ed., ch. 7 (Kaiser's empirical order rule).
    arguments
        f
        a
        dev
        fs double = 2
    end
    nb = numel(a);
    if nb < 2
        error('kaiserord:bands', 'at least two bands are required');
    end
    % R2026a 校验顺序：DEV 长度 → 频带边范围 → 频带幅度 → 边严格递增 → F 长度 → dev 正性
    if numel(dev) ~= nb
        error('signal:kaiserord:InvalidDimensionsADEV', 'a and dev must have the same length');
    end
    nf = numel(f);
    fr = zeros(1, nf);
    for kp = 1:nf
        fr(kp) = f(kp) / (fs / 2);
    end
    for kp = 1:nf
        if fr(kp) < 0 || ~(fr(kp) < 1)
            error('signal:kaiserord:InvalidRange', 'band edges must lie between 0 and fs/2');
        end
    end
    % Band magnitudes: passbands share one (non-zero) height, stopbands are 0.
    if a(1) ~= 0
        firstPass = 1;
        hpass = a(1);
    else
        firstPass = 0;
        hpass = a(2);
    end
    for k = 1:nb
        isPass = mod(k, 2) == 1;
        if firstPass == 0
            if isPass == 1
                isPass = 0;
            else
                isPass = 1;
            end
        end
        if isPass == 1
            if a(k) ~= hpass
                error('signal:kaiserord:SignalErrPassbands', 'all passbands must have the same height');
            end
        else
            if a(k) ~= 0
                error('signal:kaiserord:SignalErrStopbands', 'stopbands must be zero');
            end
        end
    end
    for kp = 2:nf
        if ~(fr(kp) > fr(kp - 1))
            error('signal:kaiserord:InvalidFreqVec', 'band edges must be strictly increasing');
        end
    end
    if nf ~= 2 * nb - 2
        error('signal:kaiserord:InvalidDimensionsLengthF', 'f must have 2*numel(a)-2 band edges');
    end
    % Deviations must be strictly positive.  R2026a rejects a negative DEV too,
    % but through an unrelated identifier; this loop is elementwise on purpose
    % so it never depends on vector reductions (kernel K2).
    for kd = 1:nb
        if ~(dev(kd) > 0)
            error('kaiserord:dev', 'band deviations must be positive');
        end
    end
    % Transition centres and narrowest width (Nyquist-normalised).
    nt = nb - 1;
    Wn = zeros(nt, 1);
    dw = 1;
    first = 1;
    for k = 1:nt
        lo = fr(2 * k - 1);
        hi = fr(2 * k);
        Wn(k) = (lo + hi) / 2;
        gap = hi - lo;
        if first == 1 || gap < dw
            dw = gap;
            first = 0;
        end
    end
    if nb == 2
        Wn = Wn(1);
    end
    dmin = min(dev);
    Att = -20 * log10(dmin);
    if Att > 50
        beta = 0.1102 * (Att - 8.7);
    elseif Att > 21
        beta = 0.5842 * (Att - 21) ^ 0.4 + 0.07886 * (Att - 21);
    else
        beta = 0;
    end
    n = ceil((Att - 7.95) / (2.285 * dw * pi));
    % A passband touching Nyquist forces a type-I (even-order) design.
    if a(nb) ~= 0
        if mod(n, 2) == 1
            n = n + 1;
        end
    end
    if nb == 2
        if a(1) ~= 0
            ftype = 'low';
        else
            ftype = 'high';
        end
    elseif nb == 3
        if a(1) ~= 0
            ftype = 'stop';
        else
            ftype = 'DC-0';
        end
    else
        if a(1) ~= 0
            ftype = 'DC-1';
        else
            ftype = 'DC-0';
        end
    end
end
