function [H, P] = hess(A)
%HESS Hessenberg form of a matrix by Householder similarity transformations.
%   H = HESS(A) returns the upper Hessenberg matrix H (zero below the first
%   subdiagonal) similar to A.  [H,P] = HESS(A) also returns the unitary
%   transformation P with A = P*H*P' and P'*P = I.
%
%   Kernel note: MATLAB documents the two-output order [P,H]; this build
%   cannot read NARGOUT (RunMat K1), so the single-output form keeps
%   MATLAB's H = HESS(A) contract and the transformation is the second
%   output.
%
%   Reference: Golub & Van Loan, Matrix Computations, 4th ed., Algorithm
%   7.4.2 (Householder reduction to Hessenberg form).
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:hess:inputMustBe2DFullSq', 'Input matrix must be square.');
    end
    H = A;
    P = eye(n);
    for k = 1:n - 2
        x = H(k + 1:n, k);
        nx = norm(x);
        if nx > 0
            v = x;
            ph = 1;
            if abs(x(1)) > 0
                ph = x(1) / abs(x(1));
            end
            v(1) = x(1) + ph * nx;
            nv = norm(v);
            if nv > 0
                v = v / nv;
                % H <- (I - 2 v v') H (I - 2 v v'), reflecting the trailing
                % block from both sides and accumulating P <- P (I - 2vv').
                w = v' * H(k + 1:n, k:n);
                H(k + 1:n, k:n) = H(k + 1:n, k:n) - 2 * (v * w);
                z = H(1:n, k + 1:n) * v;
                H(1:n, k + 1:n) = H(1:n, k + 1:n) - 2 * (z * v');
                y = P(:, k + 1:n) * v;
                P(:, k + 1:n) = P(:, k + 1:n) - 2 * (y * v');
                for i = k + 2:n
                    H(i, k) = 0;
                end
            end
        end
    end
end
