function Y = polyvalm(p, X)
%POLYVALM Evaluate polynomial with matrix argument.
%   Y = POLYVALM(P,X) evaluates the polynomial P at the square matrix X
%   using matrix multiplication (Horner's scheme).
%
%   Clean-room implementation.  Documented gap: P must be a row vector.

    d = size(X);
    if numel(d) ~= 2 || d(1) ~= d(2)
        error('MATLAB:polyvalm:inputNotSquare', 'Input matrix must be square.');
    end
    n = d(1);
    np = numel(p);
    if np == 0
        error('MATLAB:polyvalm:emptyPolynomial', 'Polynomial must not be empty.');
    end

    I = eye(n);
    Y = p(1) * I;
    for k = 2:np
        Y = Y * X + p(k) * I;
    end
end
