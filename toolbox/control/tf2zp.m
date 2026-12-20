function [z, p, k] = tf2zp(num, den)
%TF2ZP Transfer function to zero-pole-gain form.
%   [Z,P,K] = TF2ZP(NUM,DEN) with Z = roots(NUM), P = roots(DEN),
%   K = NUM(1)/DEN(1). Leading zero coefficients are stripped first, so a
%   strictly proper numerator (e.g. [0 1]) does not create a zero at 0.
    arguments
        num
        den
    end
    % R2026a: Controllib:general:DenomZeroLeadCoef — the denominator must have a
    % nonzero leading coefficient. Leading zero coefficients of NUM are legal
    % and are stripped below (strictly proper numerator), DEN is not.
    if numel(den) > 0
        if den(1) == 0
            error('tf2zp:DenomZeroLeadCoef', ...
                'the denominator must have a nonzero leading coefficient');
        end
    end
    n2 = num;
    while numel(n2) > 1 && n2(1) == 0
        n2 = n2(2:end);
    end
    d2 = den;
    while numel(d2) > 1 && d2(1) == 0
        d2 = d2(2:end);
    end
    % R2026a returns an empty zero set as a 0-by-1 column whenever the numerator
    % has at least one coefficient (tf2zp([1],[1 2 1]) -> z 0x1), but keeps the
    % 0-by-0 for a genuinely empty numerator (tf2zp([],[]) -> z 0x0).  The pole
    % ORDER is intentionally left untouched: existing comparisons depend on it.
    if numel(n2) <= 1
        if numel(n2) == 1
            z = zeros(0, 1);
        else
            z = [];
        end
    else
        z = roots(n2);
    end
    if numel(d2) <= 1
        p = [];
    else
        p = roots(d2);
    end
    a1 = n2;
    if numel(n2) > 1
        a1 = n2(1);
    end
    b1 = d2;
    if numel(d2) > 1
        b1 = d2(1);
    end
    k = a1 / b1;
end
