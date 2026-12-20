function q = quadv(fun, a, b)
%QUADV Numerically integrate a vectorized function.
%   Q = QUADV(FUN,A,B) integrates FUN over [A,B] using a fixed fine grid.
%
%   Clean-room implementation via composite Simpson's rule.  Documented gap:
%   the tolerance option is not supported.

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
