function [B, RC] = pageinv(A)
%PAGEINV Invert each 2-D page of an array and return reciprocal 1-norm
%   condition numbers.
s = size(A);
if numel(s) < 3
    B = inv(A);
    RC = 1 / (norm(A, 1) * norm(B, 1));
    return;
end
[m, n, p] = size(A);
if m ~= n
    error('pageinv:mustBeSquare', 'pageinv: each page must be square');
end
flat = zeros(m, n * p);
rc = zeros(1, p);
for k = 1:p
    Ak = A(:, :, k);
    Ik = inv(Ak);
    flat(:, (k - 1) * n + 1:k * n) = Ik;
    rc(k) = 1 / (norm(Ak, 1) * norm(Ik, 1));
end
B = reshape(flat, m, n, p);
RC = reshape(rc, 1, 1, p);
end
