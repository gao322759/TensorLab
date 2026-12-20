function sysd = c2d(sys, Ts, method)
%C2D Continuous-to-discrete conversion of a TF or SS model.
%   SYSD = C2D(SYS,TS) discretizes SYS with a zero-order hold (default).
%   SYSD = C2D(SYS,TS,METHOD) supports 'zoh', 'tustin'/'bilinear' and 'foh'.
%
%   SYS may be an SS model (any number of states, inputs and outputs) or a SISO
%   transfer function. An SS input is discretized on its four matrices:
%       ZOH   : M = [A B; 0 0]*Ts, expm(M) = [Ad Bd; 0 I]
%       Tustin: a = Ts/2, P = I - a*A:
%               Ad = P\(I + a*A), Bd = P\(B*Ts), Cd = C/P, Dd = D + a*C/P*B
%       FOH   : triangle approximation (first-order hold), 3-block exponential
%               M = [A B 0; 0 0 I; 0 0 0]*Ts, F = expm(M), G2 = F13/Ts:
%               Ad = F11, Bd = F12 + (Ad - I)*G2, Cd = C, Dd = D + C*G2
%   (Franklin, Powell & Workman, Digital Control of Dynamic Systems, 3rd ed.,
%   ch. 6; Van Loan, IEEE Trans. Auto. Control 23(3), 1978.)
%
%   TF inputs keep the exact ZOH / bilinear paths below; 'foh' on a TF is routed
%   through the same state-space construction (tf2ss -> c2d_ss -> ss2tf), so
%   both input classes share one implementation of the conversion formulas.
%
%   The result carries the sample time: SYSD.Ts = TS, so ISDT( SYSD ) is true.
%   A discrete input is rejected: prescribe D2D to resample it.
    arguments
        sys
        Ts double
        method = 'zoh'
    end
    if ~(Ts > 0)
        error('c2d:Ts', 'sample time must be positive');
    end
    if sys.Ts > 0
        error('c2d:discrete', 'first input must be a continuous-time model, use d2d to resample');
    end
    if strcmp(class(sys), 'ss')
        sysd = c2d_ss(sys, Ts, method);
        return
    end
    if strcmp(method, 'foh')
        % A TF has no direct triangle-approximation formula here: reuse the
        % state-space construction on its realization, then return to TF form.
        num = sys.Numerator;
        den = sys.Denominator;
        if numel(den) <= 1
            sysd = tf(num, den, Ts);
            return
        end
        [A, B, C, D] = tf2ss(num, den);
        sysf = c2d_ss(ss(A, B, C, D), Ts, 'foh');
        [Af, Bf, Cf, Df] = ssdata(sysf);
        [nzf, dzf] = ss2tf(Af, Bf, Cf, Df);
        sysd = tf(nzf, dzf, Ts);
        return
    end
    num = sys.Numerator;
    den = sys.Denominator;
    if strcmp(method, 'tustin') || strcmp(method, 'bilinear')
        [nz, dz] = bilinear_sub(num, den, Ts);
        sysd = tf(nz, dz, Ts);
        return
    end
    if ~strcmp(method, 'zoh')
        error('c2d:method', 'supported methods: zoh, tustin, bilinear, foh');
    end

    nd = numel(den);
    if nd <= 1
        sysd = tf(num, den, Ts);
        return
    end

    % --- exact ZOH on the controllable-canonical realization -----------------
    [A, B, C, D] = tf2ss(num, den);
    n = size(A, 1);
    mm = n + 1;
    M = zeros(mm, mm);
    for i = 1:n
        for j = 1:n
            M(i, j) = A(i, j) * Ts;
        end
        M(i, mm) = B(i) * Ts;
    end
    E = expm(M);
    if n == 1
        % Avoid 1x1 slice assignment (RunMat K2: slicing assignment only
        % supported on tensors or string arrays).
        [nz, dz] = ss2tf(E(1, 1), E(1, mm), C, D);
        sysd = tf(nz, dz, Ts);
        return
    end
    Ad = zeros(n, n);
    Bd = zeros(n, 1);
    for i = 1:n
        for j = 1:n
            Ad(i, j) = E(i, j);
        end
        Bd(i) = E(i, mm);
    end
    [nz, dz] = ss2tf(Ad, Bd, C, D);
    sysd = tf(nz, dz, Ts);
end

function sysd = c2d_ss(sys, Ts, method)
% Discretize an SS model on its four matrices (any n, m, p), then re-wrap.
    if ~(strcmp(method, 'zoh') || strcmp(method, 'tustin') || ...
            strcmp(method, 'bilinear') || strcmp(method, 'foh'))
        error('c2d:method', 'supported methods: zoh, tustin, bilinear, foh');
    end
    A = sys.A;
    B = sys.B;
    C = sys.C;
    D = sys.D;
    n = size(A, 1);
    m = size(B, 2);
    if n == 0
        % No states: static gain, only the sample time changes.
        sysd = ss(A, B, C, D, Ts);
        return
    end
    if strcmp(method, 'tustin') || strcmp(method, 'bilinear')
        a = Ts / 2;
        Id = eye(n);
        P = Id - a * A;
        Ad = P \ (Id + a * A);
        Bd = P \ (B * Ts);
        Cm = (P' \ C')';
        Dd = D + a * (Cm * B);
        sysd = ss(Ad, Bd, Cm, Dd, Ts);
        return
    end
    if strcmp(method, 'zoh')
        row1 = [A, B];
        row2 = zeros(m, n + m);
        M = [row1; row2] * Ts;
        E = expm(M);
        Ad = E(1:n, 1:n);
        Bd = E(1:n, n + 1:n + m);
        sysd = ss(Ad, Bd, C, D, Ts);
        return
    end
    % --- FOH: triangle approximation via the 3-block matrix exponential -------
    % Rows are assembled separately: a multi-row literal that mixes commas with
    % function calls is mis-parsed by the current parser.
    row1 = [A, B, zeros(n, m)];
    row2 = [zeros(m, n + m), eye(m)];
    row3 = zeros(m, n + 2 * m);
    M = [row1; row2; row3] * Ts;
    F = expm(M);
    Ad = F(1:n, 1:n);
    F12 = F(1:n, n + 1:n + m);
    G2 = F(1:n, n + m + 1:n + 2 * m) / Ts;
    Bd = F12 + (Ad - eye(n)) * G2;
    sysd = ss(Ad, Bd, C, D + C * G2, Ts);
end

function [nz, dz] = bilinear_sub(num, den, Ts)
    d = max(numel(num), numel(den)) - 1;
    nz = sub_poly(num, Ts, d);
    dz = sub_poly(den, Ts, d);
    lead = dz(1);
    dz = dz / lead;
    nz = nz / lead;
end

function q = sub_poly(p, Ts, d)
    len = numel(p);
    dp = len - 1;
    q = 0;
    for i = 1:len
        k = dp - (i - 1);
        term = p(i) * (2 / Ts) ^ k;
        c1 = 1;
        for m = 1:k
            c1 = conv(c1, [1, -1]);
        end
        c2 = 1;
        for m = 1:(d - k)
            c2 = conv(c2, [1, 1]);
        end
        q = q + term * conv(c1, c2);
    end
end
