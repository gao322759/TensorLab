function x = betaincinv(y, a, b)
%BETAINCINV Inverse of regularized incomplete beta function.
%   X = BETAINCINV(Y, A, B) returns X such that BETAINC(X, A, B) = Y.
%
%   Algorithm (clean-room): bisection on the monotone regularized
%   incomplete beta map (80 halvings, full double precision). No
%   MathWorks sources were consulted.
%
%   See also BETAINC.

    if ~(strcmp(class(y), 'double') || strcmp(class(y), 'single')) || ~(strcmp(class(a), 'double') || strcmp(class(a), 'single')) || ~(strcmp(class(b), 'double') || strcmp(class(b), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if min(min(a)) < 0 || min(min(b)) < 0
        error('MATLAB:betaincinv:PositiveW', 'A and B must be nonnegative.');
    end

    ny = numel(y);
    na = numel(a);
    nb = numel(b);

    xv = zeros(1, ny + 1);
    for k = 1:ny
        yk = y(k);
        if na > 1
            ak = a(k);
        else
            ak = a(1);
        end
        if nb > 1
            bk = b(k);
        else
            bk = b(1);
        end

        if yk <= 0
            xv(1, k) = yk;
        elseif yk >= 1
            xv(1, k) = 1;
        else
            % Bisection on the monotone BETAINC map (robust; Newton on
            % the beta ratio diverges near the tails without bracketing).
            lo = 0;
            hi = 1;
            it = 0;
            while it < 80
                mid = (lo + hi) / 2;
                fm = betainc(mid, ak, bk);
                if fm < yk
                    lo = mid;
                else
                    hi = mid;
                end
                it = it + 1;
            end
            xv(1, k) = (lo + hi) / 2;
        end
    end

    x = xv(1, 1:ny);
    if ny > 1 && size(y, 1) > size(y, 2)
        x = x.';
    end
end
