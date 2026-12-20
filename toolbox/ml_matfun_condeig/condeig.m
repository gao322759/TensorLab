function [c, V, D] = condeig(A)
%CONDEIG Condition numbers of the eigenvalues of a matrix.
%   C = CONDEIG(A) returns the condition numbers of the eigenvalues of A,
%   C(i) = 1/|v_i'*w_i| with the right eigenvector v_i and the left
%   eigenvector w_i (both normalised to unit 2-norm).
%
%   The extra outputs expose the eigendecomposition used: V (right
%   eigenvectors), D (diagonal eigenvalues).  MATLAB documents the output
%   order [V,D,S] for the multi-output form; this build cannot read NARGOUT
%   (RunMat K1), so the single-output form keeps MATLAB's C contract and the
%   eigenvectors/values follow as V and D.
%
%   Reference: condition number of a simple eigenvalue,
%   Wilkinson, The Algebraic Eigenvalue Problem, ch. 2; Golub & Van Loan,
%   Matrix Computations, 4th ed., §7.2.2.
    [m, n] = size(A);
    if m ~= n
        error('MATLAB:eig:inputMustBeSquareStandard', ...
              'Input matrix must be square.');
    end
    V = zeros(n, n);
    D = zeros(n, n);
    c = zeros(n, 1);
    if n == 0
        return
    end
    [V, D] = eig(A);
    [W, Dw] = eig(A');
    for k = 1:n
        vk = V(:, k);
        nv = norm(vk);
        if nv > 0
            V(:, k) = vk / nv;
        end
        wk = W(:, k);
        nw = norm(wk);
        if nw > 0
            W(:, k) = wk / nw;
        end
    end
    P = V' * W;
    for k = 1:n
        a = abs(P(k, k));
        if a == 0
            c(k) = Inf;
        else
            c(k) = 1 / a;
        end
    end
end
