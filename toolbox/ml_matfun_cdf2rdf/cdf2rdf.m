function [Vnew, Dnew] = cdf2rdf(V, D)
%CDF2RDF Convert a complex diagonal eigen-decomposition to real block form.
%   [VNEW,DNEW] = CDF2RDF(V,D) takes the (possibly complex) eigenvector
%   matrix V and diagonal eigenvalue matrix D produced by EIG for a real
%   matrix and returns a real VNEW and a real block-diagonal DNEW with
%   2-by-2 blocks [[a b];[-b a]] for each conjugate pair a+bi, a-bi, so
%   that A*VNEW = VNEW*DNEW still holds.
%
%   The columns of a conjugate pair are recombined with the orthonormal
%   real basis sqrt(2)*real(v), sqrt(2)*imag(v) so that the transform
%   remains unitary up to the same 2-norm normalisation EIG applies.
%
%   Reference: real Schur form construction (Golub & Van Loan, Matrix
%   Computations, 4th ed., §7.6.3); MATLAB R2026a documented semantics.
    arguments
        V
        D
    end
    [mv, nv] = size(V);
    [md, nd] = size(D);
    if mv ~= nv || md ~= nd || mv ~= md
        error('cdf2rdf:inputMismatch', ...
              'Inputs must be square matrices of the same size.');
    end
    n = mv;
    Vnew = zeros(n, n);
    Dnew = zeros(n, n);
    for i = 1:n
        for j = 1:n
            if i ~= j
                dj = D(i, j);
                if (real(dj) ~= 0) || (imag(dj) ~= 0)
                    error('cdf2rdf:inputMustBeDiagonal', ...
                          'The second input must be diagonal.');
                end
            end
        end
    end
    if isreal(D)
        Vnew = V;
        Dnew = D;
        return
    end
    k = 1;
    j = 1;
    while j <= n
        d = D(j, j);
        if imag(d) == 0
            col = V(:, j);
            Vnew(:, k) = real(col);
            Dnew(k, k) = real(d);
            k = k + 1;
            j = j + 1;
        else
            if j + 1 > n
                error('cdf2rdf:unpairedEigenvalue', ...
                      'Complex eigenvalues must occur in conjugate pairs.');
            end
            col = V(:, j);
            re = real(col);
            im = imag(col);
            Vnew(:, k) = sqrt(2) * re;
            Vnew(:, k + 1) = sqrt(2) * im;
            a = real(d);
            b = imag(d);
            Dnew(k, k) = a;
            Dnew(k, k + 1) = b;
            Dnew(k + 1, k) = -b;
            Dnew(k + 1, k + 1) = a;
            k = k + 2;
            j = j + 2;
        end
    end
end
