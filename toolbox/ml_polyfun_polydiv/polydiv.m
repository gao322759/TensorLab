function [q, r] = polydiv(b, a)
%POLYDIV Polynomial division.
%   [Q,R] = POLYDIV(B,A) divides the polynomial B by the polynomial A and
%   returns the quotient Q and remainder R (B = conv(A,Q) + R).
%
%   Clean-room implementation: long division.  The remainder is returned
%   padded to the length of B with leading zeros (MATLAB R2026a output
%   length convention).

    nb = numel(b);
    na = numel(a);
    if na == 0 || nb == 0
        error('MATLAB:polydiv:emptyInput', 'Polynomials must not be empty.');
    end
    if a(1) == 0
        error('MATLAB:polydiv:zeroLeadingCoefficient', 'Leading coefficient of the divisor must be nonzero.');
    end
    if nb < na
        q = 0;
        r = b;
        return;
    end

    rr = zeros(1, nb + 1);
    for k = 1:nb
        rr(k) = b(k);
    end
    nq = nb - na + 1;
    q = zeros(1, nq);
    for k = 1:nq
        c = rr(k) / a(1);
        q(k) = c;
        for j = 1:na
            rr(k + j - 1) = rr(k + j - 1) - c * a(j);
        end
    end

    % MATLAB returns the remainder padded to the length of B (left zeros).
    r = zeros(1, nb);
    for k = 1:na - 1
        r(nq + k) = rr(nq + k);
    end
end
