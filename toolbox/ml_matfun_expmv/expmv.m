function F = expmv(A, b, t)
%EXPMV Matrix exponential times a vector: F = exp(t*A)*b.
%   F = EXPMV(A,B,T) evaluates the action of the matrix exponential on the
%   vector B without forming expm(t*A).  B must be a real vector whose
%   length matches the order of A.  T may be a scalar (default 1) or a
%   vector of times, in which case F has one column per time.
%
%   Method: a [13/13] Pade approximant applied to the scaled matrix, then
%   applied repeatedly to the vector (scaling and squaring in the vector
%   sense).  This is the dense-vector special case of the algorithm in
%   Al-Mohy & Higham, "Computing the action of the matrix exponential, with
%   an application to exponential integrators", SIAM J. Sci. Comput. 33(2),
%   2011; see also Higham (2005) for the Pade coefficients and threshold.
    arguments
        A
        b
        t = 1
    end
    if ~(strcmp(class(A), 'double') || strcmp(class(A), 'single'))
        error('expmv:unsupportedA', ...
              'A must be a numeric matrix in this build (function handles are not supported).');
    end
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:expmv:inputMustBeSquare', 'Input matrix must be square.');
    end
    nb = numel(b);
    if nb ~= n
        error('MATLAB:expmv:sizeMustMatch', ...
              'The length of b must match the size of A.');
    end
    if ~isreal(b)
        error('expmv:bMustBeReal', 'The second input must be a real vector.');
    end
    nt = numel(t);
    F = zeros(n, nt);
    for k = 1:nt
        F(:, k) = emv_one(A, b, t(k));
    end
end

function y = emv_one(A, b, t)
    n = size(A, 1);
    y = reshape(b, n, 1);
    if t == 0
        return
    end
    M = t * A;
    nrm = norm(M, 1);
    if nrm == 0
        return
    end
    q = 13;
    c = zeros(q + 1, 1);
    c(1) = 1;
    for k = 1:q
        c(k + 1) = c(k) * (q - k + 1) / (k * (2 * q - k + 1));
    end
    theta = 5.371920351148152;
    s = 0;
    if nrm > theta
        s = ceil(log2(nrm / theta));
        M = M / (2^s);
    end
    I = eye(n);
    Q = c(q + 1) * I;
    P = c(q + 1) * I;
    for k = q:-1:1
        Q = M * Q + c(k) * I;
        P = c(k) * I - M * P;
    end
    steps = s;
    R = P \ Q;
    for k = 1:steps
        R = R * R;
    end
    y = R * y;
end

