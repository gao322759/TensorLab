function p = poly(r)
%POLY Polynomial with specified roots or characteristic polynomial.
%   P = POLY(R), where R is a vector, returns the coefficients of the
%   polynomial whose roots are the elements of R.  P = POLY(A), where A is a
%   square matrix, returns the characteristic polynomial of A.
%
%   Clean-room implementation: repeated convolution with (x - r) factors
%   (vector form) or expansion of the eigenvalues (matrix form).

    d = size(r);
    isMatrix = false;
    if numel(d) == 2
        if d(1) > 1 && d(2) > 1
            if d(1) == d(2)
                isMatrix = true;
            else
                error('MATLAB:poly:inputNotSquare', 'Input matrix must be square.');
            end
        end
    end

    if isMatrix
        ev = eig(r);
        n = numel(ev);
        p = 1;
        for k = 1:n
            q = zeros(1, numel(p) + 1);
            for j = 1:numel(p)
                q(j) = q(j) + p(j);
                q(j + 1) = q(j + 1) - p(j) * ev(k);
            end
            p = q;
        end
        return;
    end

    n = numel(r);
    p = 1;
    for k = 1:n
        q = zeros(1, numel(p) + 1);
        for j = 1:numel(p)
            q(j) = q(j) + p(j);
            q(j + 1) = q(j + 1) - p(j) * r(k);
        end
        p = q;
    end
end
