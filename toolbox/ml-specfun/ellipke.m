function [K, E] = ellipke(m)
%ELLIPKE Complete elliptic integrals of the first and second kind.
%   [K,E] = ELLIPKE(M) returns the complete elliptic integral of the first
%   kind K(M) and of the second kind E(M), where M is the parameter
%   (M = k^2) with 0 <= M <= 1. With one output only K is returned.
%
%   Algorithm (clean-room): arithmetic-geometric mean evaluation
%   (Abramowitz & Stegun 17.6). With A0 = 1, B0 = SQRT(1-M), C0 = SQRT(M)
%   and A_{n+1} = (A_n+B_n)/2, B_{n+1} = SQRT(A_n B_n),
%   C_{n+1} = (A_n-B_n)/2:
%       K = PI/(2 A_inf),   E = K (1 - SUM_{n>=0} 2^{n-1} C_n^2).
%   M = 1 returns K = Inf and E = 1 exactly.
%   No MathWorks sources were consulted.
%
%   See also ELLIPJ.
%
%   Note: real M in [0,1] only; M > 1 (complex results in MATLAB) is a
%   documented gap.

    if ~(strcmp(class(m), 'double') || strcmp(class(m), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if min(min(real(m))) < 0
        error('MATLAB:ellipke:InvalidM', 'M must be nonnegative.');
    end
    if max(max(real(m))) > 1
        error('MATLAB:ellipke:UnsupportedM', 'M greater than 1 is not supported.');
    end

    nm = numel(m);
    Kv = zeros(1, nm + 1);
    Ev = zeros(1, nm + 1);
    for k = 1:nm
        mk = real(m(k));
        if mk == 1
            Kv(1, k) = Inf;
            Ev(1, k) = 1;
        else
            a = 1;
            b = sqrt(1 - mk);
            c = sqrt(mk);
            sumc = 0.5 * mk;
            pw = 1;
            n = 0;
            while abs(c) > 1e-16 * a && n < 60
                an = (a + b) / 2;
                bn = sqrt(a * b);
                c = (a - b) / 2;
                a = an;
                b = bn;
                n = n + 1;
                sumc = sumc + pw * c * c;
                pw = 2 * pw;
            end
            Kv(1, k) = pi / (2 * a);
            Ev(1, k) = Kv(1, k) * (1 - sumc);
        end
    end

    K = Kv(1, 1:nm);
    E = Ev(1, 1:nm);
    if nm > 1
        K = reshape(K, size(m));
        E = reshape(E, size(m));
    end
end
