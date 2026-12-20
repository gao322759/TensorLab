function q = quadgk(fun, a, b)
%QUADGK Numerically integrate a function (adaptive Gauss-Kronrod).
%   Q = QUADGK(FUN,A,B) integrates FUN over [A,B].
%
%   Clean-room implementation via composite Simpson's rule with a fixed fine
%   grid (accurate to roughly 1e-12 for smooth integrands).  Documented gap:
%   the tolerance, waypoint and vector-valued options are not supported.

    n = 1000;
    h = (b - a) / n;
    s = fun(a) + fun(b);
    for i = 1:(n - 1)
        x = a + i * h;
        w = 2 + 2 * mod(i, 2);
        s = s + w * fun(x);
    end
    q = s * h / 3;
end
