function B = pagepinv(A, varargin)
%PAGEPINV Pseudoinverse of each 2-D page of an array.
s = size(A);
if numel(s) < 3
    if numel(varargin) >= 1
        B = pinv(A, varargin{1});
    else
        B = pinv(A);
    end
    return;
end
[m, n, p] = size(A);
flat = zeros(n, m * p);
for k = 1:p
    if numel(varargin) >= 1
        flat(:, (k - 1) * m + 1:k * m) = pinv(A(:, :, k), varargin{1});
    else
        flat(:, (k - 1) * m + 1:k * m) = pinv(A(:, :, k));
    end
end
B = reshape(flat, n, m, p);
end
