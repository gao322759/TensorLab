function Y = expm(A)
%EXPM Matrix exponential via scaling-and-squaring with a [13/13] Pade
%   approximant.
%   Y = EXPM(A) is the matrix exponential of a square matrix.
%
%   Algorithm: the norm of A is reduced by a power of two until the Pade
%   approximant of order 13 is accurate to working precision, then the
%   result is squared back.  The truncation threshold
%   theta_13 = 5.371920351148152 is the one derived for the 1-norm.
%
%   Reference: Higham, "The scaling and squaring method for the matrix
%   exponential revisited", SIAM J. Matrix Anal. Appl. 26(4), 2005;
%   Golub & Van Loan, Matrix Computations, 4th ed., Algorithm 10.3
%   (Pade approximation with the coefficients of the [m/m] approximant).
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:expm:inputMustBeSquare', 'Input matrix must be square.');
    end
    Y = zeros(n, n);
    if n == 0
        return
    end
    if n == 1
        Y = exp(A);
        return
    end
    q = 13;
    % Pade coefficients c_k of the [q/q] approximant of exp:
    % c_k = (2q-k)! q! / ((2q)! k! (q-k)!), built from the ratio
    % c_k = c_{k-1} (q-k+1) / (k (2q-k+1)).
    c = zeros(q + 1, 1);
    c(1) = 1;
    for k = 1:q
        c(k + 1) = c(k) * (q - k + 1) / (k * (2 * q - k + 1));
    end
    nrm = norm(A, 1);
    if nrm == 0
        Y = eye(n);
        return
    end
    theta = 5.371920351148152;
    s = 0;
    if nrm > theta
        s = ceil(log2(nrm / theta));
    end
    M = A / (2^s);
    I = eye(n);
    % Horner evaluation of q(M) = sum c_k M^k and p(M) = sum (-1)^k c_k M^k.
    Q = c(q + 1) * I;
    P = c(q + 1) * I;
    for k = q:-1:1
        Q = M * Q + c(k) * I;
        P = c(k) * I - M * P;
    end
    Y = P \ Q;
    for k = 1:s
        Y = Y * Y;
    end
end
