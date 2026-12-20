function N = pagenorm(A, varargin)
%PAGENORM Norm of each 2-D page of an array.
use_fro = false;
p = 2;
if numel(varargin) >= 1
    p = varargin{1};
    if isequal(p, 'fro')
        use_fro = true;
    elseif ~isnumeric(p)
        error('pagenorm:unknownNorm', 'pagenorm: unknown norm type');
    elseif ~(p == 1 || p == 2 || p == Inf)
        error('pagenorm:unknownNorm', 'pagenorm: unknown norm type');
    end
end
s = size(A);
if numel(s) < 3
    if use_fro
        N = norm(A, 'fro');
    else
        N = norm(A, p);
    end
    return;
end
[m, n, count] = size(A);
values = zeros(1, count);
for k = 1:count
    if use_fro
        values(k) = norm(A(:, :, k), 'fro');
    else
        values(k) = norm(A(:, :, k), p);
    end
end
N = reshape(values, 1, 1, count);
end
