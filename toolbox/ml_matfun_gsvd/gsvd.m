function [U, V, X, C, S] = gsvd(A, B)
%GSVD Generalized singular value decomposition.
%   [U,V,X,C,S] = GSVD(A,B) returns unitary U and V and a (generally
%   non-orthogonal) matrix X such that
%       A = U*C*X'   and   B = V*S*X',
%   with C'*C + S'S = I, C and S diagonal, and the generalized singular
%   values SIGMA = diag(C)./diag(S).
%
%   Construction: with M = A'*A + B'*B = R'*R (Cholesky),
%   At = A*R^-1 and Bt = B*R^-1 satisfy At'*At + Bt'*Bt = I.  The SVD
%   At = U*C*W' supplies U and C; the columns of Bt*W are orthogonal with
%   norms the entries of S.  Hence X = R'*W completes the factorization.
%
%   Reference: Golub & Van Loan, Matrix Computations, 4th ed., §8.7.3 (the
%   generalized SVD via a QR/Cholesky step and the CS decomposition); the
%   construction above is the textbook derivation with an explicit Cholesky
%   factor.  Because U, V, X carry sign/phase freedom the factorization is
%   unique only up to those choices; the vectors themselves are therefore
%   validated by the defining identities, while SIGMA is canonical.
%
%   This build requires rows(A) >= cols(A) and rows(B) >= cols(A); the
%   remaining shapes raise an identifier instead of returning a wrong
%   factorization.
    [m, p] = size(A);
    [nb, p2] = size(B);
    if p ~= p2
        error('gsvd:sizeMismatch', 'A and B must have the same number of columns.');
    end
    if m < p || nb < p
        error('gsvd:unsupportedShape', ...
              'This build requires rows(A) >= cols(A) and rows(B) >= cols(A).');
    end
    M = A' * A + B' * B;
    R = chol(M);
    Rinv = inv(R);
    At = A * Rinv;
    Bt = B * Rinv;
    [U, C, W] = svd(At);
    X = R' * W;
    S = zeros(nb, p);
    V = zeros(nb, nb);
    G = Bt * W;
    for i = 1:p
        col = G(:, i);
        s = norm(col);
        S(i, i) = s;
        if s > 1e-13
            V(:, i) = col / s;
        end
    end
    % Complete V to an orthonormal basis (columns with s = 0 and columns
    % p+1..nb are filled by Gram-Schmidt on the standard basis).
    for i = 1:nb
        need = 1;
        if i <= p
            if S(i, i) > 1e-13
                need = 0;
            end
        end
        if need == 1
            for cand_i = 1:nb
                cand = zeros(nb, 1);
                cand(cand_i) = 1;
                for j = 1:nb
                    if j ~= i
                        vj = V(:, j);
                        nvj = norm(vj);
                        if nvj > 0
                            cand = cand - (vj' * cand) * vj;
                        end
                    end
                end
                nc = norm(cand);
                if nc > 1e-10
                    V(:, i) = cand / nc;
                    break
                end
            end
        end
    end
end
