function sysc = d2c(sys, a, b)
%D2C Discrete-to-continuous conversion.
%   SYSC = D2C(SYS) converts a discrete transfer function to continuous time,
%   reading the sampling time from the model (R2026a form).  The default method
%   is 'zoh', as in R2026a.
%   SYSC = D2C(SYS,METHOD) selects 'zoh' or 'tustin'/'bilinear'.
%   SYSC = D2C(SYS,TS) / D2C(SYS,TS,METHOD) keep the explicit sampling time,
%   which R2026a does not accept (Control:transformation:d2c12) but earlier
%   TensorLab case sets use.
%
%   ZOH is the exact inverse of the zero-order-hold discretization, computed on
%   the controllable-canonical state-space model (Franklin, Powell & Workman,
%   Digital Control of Dynamic Systems, 3rd ed., ch. 6; Van Loan, IEEE Trans.
%   Auto. Control 23(3), 1978):
%       Ad = expm(A*Ts),  Bd = int_0^Ts expm(A*tau) B dtau
%   hence  A = logm(Ad)/Ts,  B = (Ad-I)\(A*Bd),  C = Cd,  D = Dd.
%   The sampling zeros created by the discretization have no continuous
%   counterpart, so the recovered model can have fewer finite zeros than the
%   discrete one — R2026a does exactly the same (d2c(c2d(1/(s+1)^2,0.1))
%   returns 1/(s+1)^2, no finite zero).
%
%   Tustin uses the bilinear substitution s = 2*(z-1)/(Ts*(z+1)).
%
%   The result is a continuous model (no sample time).
    arguments
        sys
        a = []
        b = []
    end
    method = 'zoh';
    Ts = a;
    if ischar(a)
        method = a;
        Ts = [];
        if ischar(b)
            method = b;
        end
    elseif ischar(b)
        method = b;
    end
    if numel(Ts) == 0
        Ts = sys.Ts;
    end
    % R2026a: Control:transformation:d2c08 — the method must be one of the
    % documented names.  Only 'zoh' and 'tustin' are implemented here, so
    % anything else (e.g. 'foh'/'matched') is rejected explicitly instead of
    % being silently treated as Tustin.
    num = sys.Numerator;
    den = sys.Denominator;
    if strcmpi(method, 'zoh')
        sysc = d2c_zoh(num, den, Ts);
    elseif strcmpi(method, 'tustin') || strcmpi(method, 'bilinear')
        sysc = d2c_tustin(num, den, Ts);
    else
        error('d2c:method', 'supported methods: zoh, tustin');
    end
end

function sysc = d2c_zoh(num, den, Ts)
    [Ad, Bd, Cd, Dd] = tf2ss(num, den);
    n = size(Ad, 1);
    Ac = logm(Ad) / Ts;
    M = Ad - eye(n);
    Bc = solve_lin(M, Ac * Bd);
    [nc, dc] = ss2tf(Ac, Bc, Cd, Dd);
    sysc = tf(nc, dc);
end

function x = solve_lin(M, rhs)
%SOLVE_LIN Gauss-Jordan elimination with partial pivoting for M*x = rhs.
%   Written out because the kernel's backslash is not relied upon in L7.
    n = size(M, 1);
    A = zeros(n, 2 * n);
    for i = 1:n
        for j = 1:n
            A(i, j) = M(i, j);
        end
        A(i, n + i) = 1;
    end
    r = zeros(n, 1);
    for i = 1:n
        r(i) = rhs(i);
    end
    for k = 1:n
        p = k;
        best = abs(A(k, k));
        for i = k + 1:n
            if abs(A(i, k)) > best
                best = abs(A(i, k));
                p = i;
            end
        end
        if best == 0
            error('d2c:zoh', 'zoh inverse requires (Ad-I) to be invertible');
        end
        if p ~= k
            for j = 1:(2 * n)
                tmp = A(k, j);
                A(k, j) = A(p, j);
                A(p, j) = tmp;
            end
            tmp2 = r(k);
            r(k) = r(p);
            r(p) = tmp2;
        end
        piv = A(k, k);
        for j = 1:(2 * n)
            A(k, j) = A(k, j) / piv;
        end
        r(k) = r(k) / piv;
        for i = 1:n
            if i ~= k
                f = A(i, k);
                if f ~= 0
                    for j = 1:(2 * n)
                        A(i, j) = A(i, j) - f * A(k, j);
                    end
                    r(i) = r(i) - f * r(k);
                end
            end
        end
    end
    x = r;
end

function sysc = d2c_tustin(num, den, Ts)
    d = max(numel(num), numel(den)) - 1;
    nc = inv_bilinear(num, Ts, d);
    dc = inv_bilinear(den, Ts, d);
    lead = dc(1);
    dc = dc / lead;
    nc = nc / lead;
    sysc = tf(nc, dc);
end

function q = inv_bilinear(p, Ts, d)
    len = numel(p);
    dp = len - 1;
    q = 0;
    for i = 1:len
        k = dp - (i - 1);
        term = p(i);
        c1 = 1;
        for m = 1:k
            c1 = conv(c1, [Ts / 2, 1]);
        end
        c2 = 1;
        for m = 1:(d - k)
            c2 = conv(c2, [-Ts / 2, 1]);
        end
        q = q + term * conv(c1, c2);
    end
end
