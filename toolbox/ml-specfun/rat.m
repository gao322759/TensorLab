function [N, D] = rat(x)
%RAT Rational approximation.
%   [N,D] = RAT(X) returns arrays N and D such that N./D approximates X to
%   within the default tolerance 1E-6*NORM(X(:),1), using continued
%   fraction expansions. N and D have the same shape as X and contain
%   integers stored as doubles.
%
%   Algorithm (clean-room): classical continued-fraction (Euclidean)
%   convergents H_k/K_k with the three-term recurrence
%       H_k = Q_k H_{k-1} + H_{k-2},  K_k = Q_k K_{k-1} + K_{k-2},
%   stopped when |X - H_k/K_k| <= TOL. Reference: Numerical Recipes
%   ch.5 (rational approximation). No MathWorks sources were consulted.
%
%   See also RATS.

    if ~(strcmp(class(x), 'double') || strcmp(class(x), 'single'))
        error('MATLAB:math:mustBeFloat', 'Invalid data type. Argument must be double or single.');
    end

    nx = numel(x);
    ssum = 0;
    for k = 1:nx
        ssum = ssum + abs(real(x(k)));
    end
    tol = 1e-6 * ssum;

    Nv = zeros(1, nx + 1);
    Dv = zeros(1, nx + 1) + 1;
    for k = 1:nx
        xk = real(x(k));
        if xk == 0
            Nv(1, k) = 0;
            Dv(1, k) = 1;
        else
            if xk < 0
                sg = -1;
            else
                sg = 1;
            end
            a = abs(xk);
            h0 = 0;
            h1 = 1;
            k0 = 1;
            k1 = 0;
            b = a;
            it = 0;
            conv = 0;
            while it < 64 && ~conv
                q = floor(b);
                h2 = q * h1 + h0;
                k2 = q * k1 + k0;
                h0 = h1;
                h1 = h2;
                k0 = k1;
                k1 = k2;
                if k1 ~= 0 && abs(a - h1 / k1) <= tol
                    conv = 1;
                else
                    remv = b - q;
                    if remv == 0 || ~isfinite(remv)
                        conv = 1;
                    else
                        b = 1 / remv;
                        if ~isfinite(b)
                            conv = 1;
                        end
                    end
                end
                it = it + 1;
            end
            Nv(1, k) = sg * h1;
            Dv(1, k) = k1;
        end
    end

    N = Nv(1, 1:nx);
    D = Dv(1, 1:nx);
    if nx > 1
        N = reshape(N, size(x));
        D = reshape(D, size(x));
    end
end
