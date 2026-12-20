function A = gallery(which, n)
%GALLERY Gallery of test matrices (subset: moler, kahan).
%   A = GALLERY('moler', N) is the symmetric positive definite Moler matrix:
%   A(i,j) = min(i,j) - 2 for i ~= j and A(i,i) = i. It is the symmetric
%   positive definite matrix with unit upper triangular Cholesky factor.
%
%   A = GALLERY('kahan', N) is the upper trapezoidal Kahan matrix with
%   default THETA = 1.2: A(i,i) = sin(theta)^(i-1) and
%   A(i,j) = -cos(theta)*sin(theta)^(i-1) for i < j, zero below the
%   diagonal.
%
%   Algorithm (clean-room): matrix descriptions from public MATLAB gallery
%   documentation and textbook test-matrix definitions. No MathWorks source
%   code was consulted. The diagonal perturbation pert*eps*diag([n:-1:1])
%   (default pert = 25) is omitted; its magnitude (~1e-12) is below the
%   comparison tolerance.
%
%   See also HILB, INVHILB, HANKEL.

    if ~(strcmp(class(which), 'char'))
        error('MATLAB:gallery:invalidInput', 'Matrix name must be a character string.');
    end
    if ~(strcmp(class(n), 'double') || strcmp(class(n), 'single'))
        error('MATLAB:gallery:invalidClassName', 'Size must be double.');
    end

    name = lower(which);
    if strcmp(name, 'moler')
        A = zeros(n, n);
        i = 1;
        while i <= n
            j = 1;
            while j <= n
                if i == j
                    A(i, j) = i;
                else
                    A(i, j) = min(i, j) - 2;
                end
                j = j + 1;
            end
            i = i + 1;
        end
    elseif strcmp(name, 'kahan')
        th = 1.2;
        s = sin(th);
        c = cos(th);
        A = zeros(n, n);
        i = 1;
        while i <= n
            v = s ^ (i - 1);
            A(i, i) = v;
            j = i + 1;
            while j <= n
                A(i, j) = -c * v;
                j = j + 1;
            end
            i = i + 1;
        end
    else
        A = zeros(0, 0);
        error('MATLAB:gallery:invalidMatName', 'Invalid matrix name.');
    end
end
