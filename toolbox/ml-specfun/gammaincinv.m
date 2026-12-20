function x = gammaincinv(y, a)
%GAMMAINCINV Inverse of the regularized incomplete gamma function.
%   X = GAMMAINCINV(Y,A) returns X such that GAMMAINC(X,A) = Y, for
%   Y in [0,1] and A > 0.
%
%   Algorithm (clean-room): bounded bisection on the monotone map
%   X -> P(A,X), with an exponentially growing upper bracket and 120
%   halvings (full double precision). No MathWorks sources were consulted.
%
%   See also GAMMAINC.

    if ~(strcmp(class(y), 'double') || strcmp(class(y), 'single')) || ~(strcmp(class(a), 'double') || strcmp(class(a), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end
    if min(min(real(a))) <= 0
        error('MATLAB:gammaincinv:ANonPositive', 'A must be positive.');
    end

    ny = numel(y);
    na = numel(a);
    xv = zeros(1, ny + 1);
    for k = 1:ny
        yk = real(y(k));
        if na > 1
            ak = real(a(k));
        else
            ak = real(a(1));
        end

        if yk <= 0
            xv(1, k) = 0;
        elseif yk >= 1
            xv(1, k) = Inf;
        else
            lo = 0;
            hi = ak + 20 * sqrt(ak) + 20;
            it = 0;
            while gammainc(hi, ak) < yk && it < 200
                hi = 2 * hi;
                it = it + 1;
            end
            if yk <= 0.5
                % Lower tail: bisect on the monotonically increasing P(A,X).
                it = 0;
                while it < 120
                    mid = (lo + hi) / 2;
                    if gammainc(mid, ak) < yk
                        lo = mid;
                    else
                        hi = mid;
                    end
                    it = it + 1;
                end
            else
                % Upper tail: bisect on Q(A,X) = 1-Y, evaluated as the
                % accurate difference in the series region and by the
                % continued fraction in the tail (1-P loses all digits
                % when Y is close to 1).
                qt = 1 - yk;
                it = 0;
                while it < 120
                    mid = (lo + hi) / 2;
                    if mid < ak + 1
                        qv = 1 - gammainc(mid, ak);
                    else
                        tiny = 1e-300;
                        bcf = mid + 1 - ak;
                        ccf = 1 / tiny;
                        dcf = 1 / bcf;
                        h = dcf;
                        conv = 0;
                        jt = 0;
                        while jt < 500 && ~conv
                            jt = jt + 1;
                            an = -jt * (jt - ak);
                            bcf = bcf + 2;
                            dcf = an * dcf + bcf;
                            if abs(dcf) < tiny
                                dcf = tiny;
                            end
                            ccf = bcf + an / ccf;
                            if abs(ccf) < tiny
                                ccf = tiny;
                            end
                            dcf = 1 / dcf;
                            del = dcf * ccf;
                            h = h * del;
                            if abs(del - 1) < 1e-17
                                conv = 1;
                            end
                        end
                        qv = exp(-mid + ak * log(mid) - gammaln(ak)) * h;
                    end
                    if qv > qt
                        lo = mid;
                    else
                        hi = mid;
                    end
                    it = it + 1;
                end
            end
            xv(1, k) = (lo + hi) / 2;
        end
    end

    x = xv(1, 1:ny);
    if ny > 1 && size(y, 1) > size(y, 2)
        x = x.';
    end
end
