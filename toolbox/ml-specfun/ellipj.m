function [sn, cn, dn] = ellipj(u, m)
%ELLIPJ Jacobi elliptic functions.
%   [SN,CN,DN] = ELLIPJ(U,M) evaluates the Jacobi elliptic functions
%   SN(U|M), CN(U|M), DN(U|M) elementwise, where M is the parameter
%   (M = k^2) with 0 <= M <= 1.
%
%   Algorithm (clean-room): descending Landen (arithmetic-geometric)
%   transformation (Abramowitz & Stegun 16.4 and 17.6). The parameter is
%   reduced to zero by repeated square roots, the trigonometric functions
%   of the scaled argument are formed, and the elliptic functions are
%   recovered by the backward recursion
%       DN_new = (E_n + A*C)/(B + A*C)  with  A -> C*A, C -> DN*C.
%   M = 0 gives SN = SIN(U), CN = COS(U), DN = 1; M = 1 gives
%   SN = TANH(U), CN = DN = SECH(U).
%   No MathWorks sources were consulted.
%
%   See also ELLIPKE.
%
%   Note: real U and 0 <= M <= 1 only; M > 1 (complex results in MATLAB)
%   is a documented gap.

    if ~(strcmp(class(u), 'double') || strcmp(class(u), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if ~(strcmp(class(m), 'double') || strcmp(class(m), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if min(min(real(m))) < 0
        error('MATLAB:ellipj:InvalidM', 'M must be nonnegative.');
    end
    if max(max(real(m))) > 1
        error('MATLAB:ellipj:UnsupportedM', 'M greater than 1 is not supported.');
    end

    nu = numel(u);
    nm = numel(m);
    snv = zeros(1, nu + 1);
    cnv = zeros(1, nu + 1);
    dnv = zeros(1, nu + 1);
    em = zeros(1, 20);
    en = zeros(1, 20);
    for k = 1:nu
        uk = real(u(k));
        if nm > 1
            mk = real(m(k));
        else
            mk = real(m(1));
        end

        if mk == 0
            sn = sin(uk);
            cn = cos(uk);
            dn = 1;
        elseif mk == 1
            th = tanh(uk);
            ch = 1 / cosh(uk);
            sn = th;
            cn = ch;
            dn = ch;
        else
            emc = 1 - mk;
            a = 1;
            dn = 1;
            c = 0;
            l = 0;
            conv = 0;
            while l < 20 && ~conv
                l = l + 1;
                em(l) = a;
                emc = sqrt(emc);
                en(l) = emc;
                c = 0.5 * (a + emc);
                if abs(a - emc) <= 1e-14 * a
                    conv = 1;
                else
                    emc = a * emc;
                    a = c;
                end
            end
            uu = uk * c;
            sn = sin(uu);
            cn = cos(uu);
            if sn ~= 0
                a2 = cn / sn;
                c2 = a2 * c;
                i = l;
                while i >= 1
                    bb = em(i);
                    a2 = c2 * a2;
                    c2 = dn * c2;
                    dn = (en(i) + a2) / (bb + a2);
                    a2 = c2 / bb;
                    i = i - 1;
                end
                a2 = 1 / sqrt(c2 * c2 + 1);
                if sn >= 0
                    sn = a2;
                else
                    sn = -a2;
                end
                cn = c2 * sn;
            end
        end

        snv(1, k) = sn;
        cnv(1, k) = cn;
        dnv(1, k) = dn;
    end

    sn = snv(1, 1:nu);
    cn = cnv(1, 1:nu);
    dn = dnv(1, 1:nu);
    if nu > 1
        sn = reshape(sn, size(u));
        cn = reshape(cn, size(u));
        dn = reshape(dn, size(u));
    end
end
